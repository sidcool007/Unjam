class_name StageTheme
extends RefCounted
## Identity of each campaign stage: an emblem, an accent colour and a one-line promise of what makes the stage
## different. Used by the level list, the stage announcement and the game screen. Colours are all dark/mid
## enough for a white emblem on top (>= 3:1) and for use as a graphic on the paper background.

const THEMES := {
	1: ["dot", "2a7fc0", "Learn the moves."],
	2: ["squeeze", "a8620d", "Every slot counts."],
	3: ["gauge", "c23a3a", "Beat the counter."],
	4: ["lock", "7a52c9", "Open the right way."],
	5: ["tag", "0f8179", "Trays with rules."],
	6: ["snow", "2c7ba6", "Wait for the thaw."],
	7: ["star", "a87a00", "Put it all together."],
	8: ["chevrons", "5b6472", "All the rules, less room."],
	9: ["diamond", "8e3f9e", "Plan before you tap."],
	10: ["crown", "9a6700", "Only the sharp survive."],
	11: ["bolt", "bf3a2b", "Big boards, tight limits."],
	12: ["maze", "5a46b0", "Long solutions, hidden dead ends."],
	13: ["spikes", "a8451f", "Locks, ice and reserved trays."],
	14: ["peak", "2d6a4f", "Five kinds, almost no slack."],
	15: ["flag", "1f6f8b", "Six of a kind."],
	16: ["burst", "9c2f6e", "One empty tray. Three locks."],
	17: ["switch", "b5570c", "Some trays only give, some only take."],
	18: ["crystal", "2878a8", "Ice everywhere. Mind the thaw."],
	19: ["castle", "6b4f3a", "Deep trays, six of a kind."],
	20: ["sun", "a87000", "Stacked locks, reserved trays."],
	21: ["infinity", "3b3f8f", "Almost no spare room."],
}


static func has(stage: int) -> bool:
	return THEMES.has(stage)


static func glyph(stage: int) -> String:
	return str((THEMES.get(stage, THEMES[1]) as Array)[0])


static func accent(stage: int) -> Color:
	return Color(str((THEMES.get(stage, THEMES[1]) as Array)[1]))


static func tagline(stage: int) -> String:
	return str((THEMES.get(stage, THEMES[1]) as Array)[2])


static func title(stage: int) -> String:
	return str(CampaignText.STAGES.get(stage, ""))
