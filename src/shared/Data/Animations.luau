-- Animation clips, made for this game's hero rigs. "from" and "to" pick the good part of the recording (seconds),
-- "hit" is the moment the blow lands, and "speed" is how fast it plays. "turn" corrects a clip that was recorded
-- facing sideways, and "tip" turns the weapon along a raised arm, or upright beside a hanging one if it is below 0 (all
-- in degrees). "aim" is for bows: the clip only gives the stance, and Archer points the arms this many degrees above the
-- horizon. "face" is how a hero with several faces looks meanwhile.
return {
	ready = { id = "rbxassetid://91700382362269", loop = true },
	stand = { id = "rbxassetid://105469124821950", loop = true },
	staffStand = { id = "rbxassetid://105469124821950", loop = true, tip = -58 },
	run = { id = "rbxassetid://507767714", loop = true, speed = 1.3 },
	slash = { id = "rbxassetid://115471932440812", from = 0.95, hit = 1.42, to = 2.1, speed = 1.8 },
	flurry = { id = "rbxassetid://103133577908757", from = 0.55, hit = 0.9, to = 2.9, speed = 1.5 },
	thrust = { id = "rbxassetid://76469802001174", from = 0, hit = 0.25, to = 0.7, speed = 1.1, turn = 90 },
	spin = { id = "rbxassetid://132282002993105", from = 1.05, hit = 1.65, to = 2.3, speed = 1.5 },
	slam = { id = "rbxassetid://78104171994086", from = 3.2, hit = 4.4, to = 5.2, speed = 1.4 },
	command = { id = "rbxassetid://99279770074405", from = 1.9, hit = 3.7, to = 4.3, speed = 1.2 },
	cast = { id = "rbxassetid://128241867078627", from = 0, hit = 0.45, to = 1.3, speed = 1.3 },
	call = { id = "rbxassetid://101489236866402", from = 0.6, hit = 1.5, to = 2.4, speed = 1.7, face = "Closed" },
	pray = { id = "rbxassetid://101489236866402", from = 0.6, hit = 3.0, to = 3.6, speed = 1.2, face = "Closed" },
	embrace = { id = "rbxassetid://101489236866402", from = 2.8, hit = 3.2, to = 3.6, speed = 0.55, face = "Closed" },
	king = { id = "rbxassetid://96922851147787", from = 1.5, hit = 3.5, to = 4.0, speed = 1.2 },
	shieldSlam = { id = "rbxassetid://92236189830830", from = 1.2, hit = 2.3, to = 3.5, speed = 1.3 },
	drum = { id = "rbxassetid://93164723337998", from = 0.6, hit = 1.5, to = 4.0, speed = 1.5 },
	bowShot = { id = "rbxassetid://80599074147397", from = 1.2, hit = 1.6, to = 1.95, speed = 0.7, turn = -75, aim = 0, face = "Stern" },
	bowSky = { id = "rbxassetid://80599074147397", from = 1.2, hit = 1.6, to = 1.95, speed = 0.7, turn = -75, aim = 58, face = "Stern" },
	hurt = { id = "rbxassetid://113129638701886", from = 0.9, to = 2.0, speed = 1.8, face = "Closed" },
	victory = { id = "rbxassetid://92600717430253", from = 1.3, hit = 1.9, to = 2.5, speed = 1.2, tip = 80, face = "Happy" },
}
