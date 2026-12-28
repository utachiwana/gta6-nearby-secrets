--!strict
-- Nearby Secrets: the numbers and buttons that are not in the Lookout's menu. Everything else is set in the game: call him
-- and his menu opens. Saving this file takes effect the next time the game starts.
return {
	-- A short hold marks the area of the last message, a long one opens his menu. An empty list of buttons turns both off.
	buttons = { "R3", "DPAD_LEFT" },
	hold = 0.35, -- seconds
	hold_long = 1.2,

	neighbours = 60, -- metres: places whose circles are this close to you come with the same text
	most = 5, -- places with one text. Each can be marked on its own
	gap = 12, -- seconds between two messages, so that one can be read before the next
	less_often = 180, -- seconds between two messages about what is set to "Less Often"
}
