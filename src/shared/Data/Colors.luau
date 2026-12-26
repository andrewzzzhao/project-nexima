-- The colours of a hero, a form or an enemy: their own if they have any, or else those of their element.
local Elements = require(script.Parent.Elements)

return function(def)
	return def.colors or Elements[def.element]
end
