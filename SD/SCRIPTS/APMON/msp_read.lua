-- SPDX-License-Identifier: Apache-2.0
-- Bounded MSPv1 framing for foreground CRSF reads. EdgeTX checks the outer CRC.
-- Project version: 1.5.1
-- Updated: 2026-11-30
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex (code and tests)
local M = {response = 0x7B}
local fc, radio = 0xC8, 0xEA
local allowed = {[1]=true, [2]=true, [3]=true, [101]=true}

function M.push(command, sequence)
  if allowed[command] and type(crossfireTelemetryPush) == 'function' then
    return crossfireTelemetryPush(0x7A, {fc, radio, 0x30 + sequence % 16, 0, command, command})
  end
end

function M.validBytes(p)
  if type(p) ~= 'table' or #p > 64 then return false end
  for i = 1, #p do
    local b = p[i]
    if type(b) ~= 'number' or b < 0 or b > 255 or b % 1 ~= 0 then return false end
  end
  return true
end

function M.reader(command, minLength, maxLength)
  local pending, size, sequence
  return function(p)
    if type(p) ~= 'table' or p[1] ~= radio or p[2] ~= fc then return end
    if not M.validBytes(p) or #p < 3 then pending = nil; return false end
    local flags, i = p[3], 4
    local seq = flags % 16
    if math.floor(flags / 16) % 2 == 1 then
      local interrupted = pending ~= nil
      pending = nil
      if #p < 5 then return false end
      if p[5] ~= command then
        if interrupted then return false end
        return
      end
      size = p[4]
      if math.floor(flags / 32) ~= 1 or size < minLength or size > maxLength then return false end
      pending, i = '', 6
    elseif not pending then return
    elseif math.floor(flags / 32) ~= 1 or seq ~= (sequence + 1) % 16 or #p < 4 then
      pending = nil
      return false
    end
    sequence = seq
    for j = i, math.min(#p, i + size - #pending - 1) do
      pending = pending .. string.char(p[j])
    end
    if #pending == size then
      local value = pending
      pending = nil
      return value
    end
    return nil, true -- Matching first frame received, awaiting continuation.
  end
end

return M
