-- Keyboard and gamepad controls for battle. Touch uses the on-screen buttons.
local UIKit = require(script.Parent.UIKit)

local KC = Enum.KeyCode

local BattleInput = {}

BattleInput.KEYS = {
	basic = { KC.Q, KC.ButtonX },
	skill = { KC.E, KC.ButtonY },
	special = { KC.R, KC.ButtonB },
	ultimate1 = { KC.One, KC.DPadLeft },
	ultimate2 = { KC.Two, KC.DPadUp },
	ultimate3 = { KC.Three, KC.DPadRight },
	ultimate4 = { KC.Four, KC.DPadDown },
	previousTarget = { KC.A, KC.ButtonL1 },
	nextTarget = { KC.D, KC.ButtonR1 },
	auto = { KC.V, KC.ButtonL3 },
	settings = { KC.P, KC.ButtonR3 },
}

function BattleInput.bind(onAction)
	return UIKit.keys(BattleInput.KEYS, 3000, onAction)
end

-- A chip that shows the key for an action.
function BattleInput.hint(parent, action, properties)
	local keys = BattleInput.KEYS[action]
	return UIKit.keyHint(parent, keys[1], keys[2], properties)
end

return BattleInput
