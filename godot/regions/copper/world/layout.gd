extends RefCounted
## Metres on the RegionSpace floor. Site markers stay on the dry, level walking surface.

const PATHS := [
	# An east-west towpath on either side of the water, linked by three crossings.
	[2.15,[Vector2(-24,17),Vector2(-18.5,17.1),Vector2(-14,17.7),Vector2(-6,18.3),Vector2(3.2,17.6),Vector2(15,16.3),Vector2(22,17)]],
	[1.46,[Vector2(-24,5.9),Vector2(-18.5,5.3),Vector2(-8,6.45),Vector2(.6,5.7),Vector2(8,5.8),Vector2(15.7,6.15),Vector2(22.7,5.2)]],
	[1.64,[Vector2(-24,-4.75),Vector2(-18,-5.05),Vector2(-10,-5.9),Vector2(-2,-5.9),Vector2(7,-5.7),Vector2(13.5,-5.4),Vector2(21.3,-4.4)]],
	[2.28,[Vector2(-16.1,17.7),Vector2(-16.15,10.2),Vector2(-16,4.0),Vector2(-16,-4),Vector2(-16.6,-7.7),Vector2(-17,-12.1)]],
	[1.39,[Vector2(1.05,17.7),Vector2(1.05,10),Vector2(1.05,5.5),Vector2(1.05,0),Vector2(1.05,-5.7),Vector2(2.4,-12),Vector2(2.25,-22)]],
	[1.45,[Vector2(21,17),Vector2(18,12.7),Vector2(16.6,7.8),Vector2(13.45,4),Vector2(13.45,-4),Vector2(15,-9),Vector2(15,-12.1)]],
	[.82,[Vector2(-16,8.5),Vector2(-12.2,10.06),Vector2(-9.45,10.06)]],
	[1.22,[Vector2(2.85,-13.1),Vector2(6,-15.0),Vector2(9.8,-13.4),Vector2(12.2,-11.2)]],
]

# Ground solids, and separate roof bands for the camera above head height.
const CHANNEL_SEGMENTS := 4
const COLLISION := [
	# The map colors these first four channel shapes. The gaps are the crossings.
	[Vector3(-22.5,.4,.55),Vector3(9,1,6.6)],
	[Vector3(-7.875,.4,.55),Vector3(11.9,1,6.6)],
	[Vector3(7.25,.4,.55),Vector3(8.7,1,6.6)],
	[Vector3(20.9,.4,.55),Vector3(12.2,1,6.6)],
	# Bridge parapets. No vertical faces in the clear centre of a landing.
	[Vector3(-18.18,.38,.55),Vector3(.32,.76,7.4)],
	[Vector3(-13.67,.38,.55),Vector3(.32,.76,7.4)],
	[Vector3(-1.51,.59,.55),Vector3(.64,1.18,7.4)],
	[Vector3(3.16,.65,.55),Vector3(.64,1.3,7.4)],
	[Vector3(11.75,.41,.55),Vector3(.24,.82,7.3)],
	[Vector3(14.65,.41,.55),Vector3(.24,.82,7.3)],
	# Dry-roof namehouse with south and east entries; the long wall holds the name plates.
	[Vector3(-17,1.43,7.1),Vector3(7.95,2.86,.34)],
	[Vector3(-20.8,1.43,11.3),Vector3(.37,2.86,8.4)],
	[Vector3(-13.2,1.43,8.0),Vector3(.37,2.86,2.0)],
	[Vector3(-13.2,1.43,13.12),Vector3(.37,2.86,5)],
	[Vector3(-19.89,1.43,15.48),Vector3(1.82,2.86,.34)],
	[Vector3(-13.92,1.43,15.48),Vector3(1.44,2.86,.34)],
	[Vector3(-18.61,.55,10.6),Vector3(2.0,1.1,1.5)],
	[Vector3(-16.25,.59,11.1),Vector3(1.76,1.18,1.05)],
	[Vector3(-17,3.54,11.3),Vector3(8.85,.32,9.3)],
	# Reed-room. Low bed and wash shelf leave an open centre and two ways out.
	[Vector3(-8.1,1.34,8.04),Vector3(5.3,2.68,.31)],
	[Vector3(-5.6,1.34,10.75),Vector3(.32,2.68,5.42)],
	[Vector3(-10.6,1.34,8.4),Vector3(.32,2.68,.72)],
	[Vector3(-10.6,1.34,12.65),Vector3(.32,2.68,1.64)],
	[Vector3(-6.48,.39,11.62),Vector3(1.32,.78,2.02)],
	[Vector3(-8.1,3.37,10.78),Vector3(5.85,.28,6.1)],
	# Tollhouse. The south gable has an open work bay, with a second gap to the west yard.
	[Vector3(-17.55,1.54,-17.35),Vector3(7.2,3.08,.44)],
	[Vector3(-14.15,1.54,-13.75),Vector3(.45,3.08,7.4)],
	[Vector3(-21,1.54,-16.2),Vector3(.45,3.08,2.35)],
	[Vector3(-21,1.54,-10.65),Vector3(.45,3.08,1.22)],
	[Vector3(-17.8,.51,-15.5),Vector3(2.72,1.02,1.64)],
	[Vector3(-15.27,.55,-13.93),Vector3(.87,1.1,2.15)],
	[Vector3(-17.55,3.68,-13.75),Vector3(8.15,.42,8.05)],
	# Foundry and open workshop porch.
	[Vector3(15.55,1.8,-18.48),Vector3(13.3,3.6,.6)],
	[Vector3(9.14,1.8,-14.92),Vector3(.46,3.6,7.0)],
	[Vector3(22.05,1.8,-15.24),Vector3(.48,3.6,6.34)],
	[Vector3(9.25,1.9,-8.7),Vector3(.54,3.8,.56)],
	[Vector3(21.9,1.9,-8.7),Vector3(.54,3.8,.56)],
	[Vector3(17.85,1.55,-15.6),Vector3(4.2,3.1,3.75)],
	[Vector3(20.71,1.28,-17.18),Vector3(1.6,2.56,1.82)],
	[Vector3(13.45,.56,-12.4),Vector3(2.32,1.12,1.04)],
	[Vector3(10.43,.68,-16),Vector3(1.45,1.36,2.35)],
	[Vector3(15.6,4.30,-13.5),Vector3(14.1,.38,10.81)],
	[Vector3(21.38,1.4,-6.76),Vector3(4.27,2.8,.38)],
	[Vector3(23.37,1.4,-4.89),Vector3(.38,2.8,3.7)],
	[Vector3(21.95,.49,-5.7),Vector3(1.45,.98,1.0)],
	[Vector3(21.34,3.38,-4.88),Vector3(4.72,.35,4.6)],
	# Tow shed, overturned cart, lime stack, broken levee, headrace gears and exit pillars.
	[Vector3(17.99,1.24,8),Vector3(5.7,2.48,.35)],
	[Vector3(20.75,1.24,10.04),Vector3(.35,2.48,4.05)],
	[Vector3(15.24,1.31,11.93),Vector3(.28,2.62,.28)],
	[Vector3(17.98,3.17,10.12),Vector3(6.14,.28,4.8)],
	[Vector3(18.9,.51,9.04),Vector3(1.62,1.02,1.07)],
	[Vector3(-22.83,.58,-7.75),Vector3(2.1,1.16,2.42)],
	[Vector3(-24.68,.64,-2.76),Vector3(1.68,1.28,1.58)],
	[Vector3(-20.56,.60,-2.63),Vector3(1.28,1.2,.75)],
	[Vector3(8.10,.35,13.07),Vector3(.71,.70,.55)],
	[Vector3(4.28,.97,2.65),Vector3(1.37,1.94,1.58)],
	[Vector3(-24,1.51,18.79),Vector3(1.4,3.02,1.55)],
	[Vector3(23.29,.56,17.01),Vector3(1.86,1.12,1.8)],
	[Vector3(22.51,1.22,17.01),Vector3(.24,2.44,.24)],
	[Vector3(24.07,1.22,17.01),Vector3(.24,2.44,.24)],
	[Vector3(23.29,2.39,17.01),Vector3(1.93,.26,.26)],
	[Vector3(-.2,1.66,-21.5),Vector3(1.6,3.32,1.64)],
	[Vector3(5.33,1.42,-20.3),Vector3(1.27,2.84,1.67)],
	[Vector3(-24.9,.67,11.6),Vector3(.34,1.34,.34)],
	[Vector3(-8.6,.67,-18.3),Vector3(.34,1.34,.34)],
	[Vector3(24.9,.67,7.3),Vector3(.34,1.34,.34)],
	[Vector3(7.5,.67,-8.4),Vector3(.34,1.34,.34)],
]
