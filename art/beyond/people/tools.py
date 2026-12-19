"""Make the Beyond hand props with Blender 4.5 / bpy.

Run with Python -B from anywhere. Dimensions are Godot metres, +Y up, +Z
forward. The origin is the centre of the right-hand grip. Contact points in
profiles.gd are measured in these same tool-local coordinates.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))
from art.glass.people import tools as mesh

mesh.DEST = ROOT / "godot/regions/beyond/people/models"
mesh.COLORS.update({
    "pottery": ("a87865", .0, .87),
    "glaze": ("477779", .04, .36),
    "pear": ("aaa04e", .0, .72),
    "crust": ("a36a38", .0, .86),
    "reed": ("b6a075", .0, .93),
    "bronze": ("9a7550", .48, .55),
})
block, rod, loop = mesh.block, mesh.rod, mesh.loop
XY = ((1, 0, 0), (0, 1, 0))


def bell_rope():
    for z in (-.023, 0, .023):
        loop((-.047, -.120, z), XY, (.110, .132), .013, "hemp", 18)
    for y in (-.022, -.011, 0, .011):
        rod((-.032, y, -.043), (.012, y, .036), .008, "red wool", sides=8)
    rod((-.148, -.153, .022), (-.127, -.242, .031), .012, "hemp", tip=.011)
    rod((-.127, -.240, .031), (-.157, -.292, .012), .012, "reed", tip=.006)


def shuttle():
    for z in (-.020, .020):
        block((-.086, .004, z), (.191, .034, .021), "ash", .007)
    for x, direction in ((.009, 1), (-.183, -1)):
        rod((x, .004, 0), (x + .052 * direction, .004, 0), .026, "ash", tip=.003, sides=8)
    rod((-.150, .007, 0), (-.029, .007, 0), .014, "indigo", sides=14)
    for x in (-.134, -.122, -.103, -.094, -.079, -.057):
        rod((x, .007, 0), (x + .006, .007, 0), .015, "cloth", sides=12)


def pear():
    for y0, y1, r0, r1 in ((-.070, -.053, .012, .038), (-.053, -.020, .038, .046),
                           (-.020, .010, .046, .037), (.010, .038, .037, .025),
                           (.038, .053, .025, .014)):
        rod((0, y0, 0), (0, y1, 0), r0, "pear", tip=r1, sides=16)
    rod((0, .053, 0), (-.006, .076, .006), .004, "blackwood", tip=.002, sides=7)


def bowl():
    # Build both wall faces and the lip; its silhouette stays open in close-ups.
    from math import cos, sin, tau

    rows = ((0, .042), (.012, .102), (.046, .142), (.088, .159),
            (.087, .147), (.043, .130), (.023, .087), (.023, 0))
    count = 24
    vertices = [mesh.xyz((-.145 + radius*cos(i*tau/count), y-.070, radius*sin(i*tau/count)))
                for y, radius in rows for i in range(count)]
    faces = [(a*count + i, a*count + (i+1)%count,
              (a+1)*count + (i+1)%count, (a+1)*count+i)
             for a in range(len(rows)-1) for i in range(count)]
    # Close the circular foot and use a single vertex for the inside floor.
    del vertices[-count+1:]
    center = len(vertices)-1
    faces[-count:] = [(a, b, center) for a,b,_,_ in faces[-count:]]
    faces.append(tuple(reversed(range(count))))
    data = mesh.bpy.data.meshes.new("Thrown bowl")
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = mesh.bpy.data.objects.new("Thrown bowl", data)
    mesh.bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    mesh.bpy.context.view_layer.objects.active = obj
    mesh.paint(obj, "pottery")
    mesh.paint(obj, "glaze")
    for face in data.polygons:
        face.use_smooth = len(face.vertices) == 4
        if 2*count <= face.index < 6*count:
            face.material_index = 1
    mesh.bpy.ops.object.mode_set(mode="EDIT")
    mesh.bpy.ops.mesh.select_all(action="SELECT")
    mesh.bpy.ops.mesh.normals_make_consistent(inside=False)
    mesh.bpy.ops.object.mode_set(mode="OBJECT")
    rod((-.145, -.083, 0), (-.145, -.068, 0), .043, "pottery", sides=count)


def clapper():
    rod((0, -.048, 0), (0, -.012, 0), .015, "iron", tip=.027)
    rod((0, -.012, 0), (0, .038, 0), .027, "bronze", tip=.016)
    rod((0, .038, 0), (0, .201, 0), .016, "iron", tip=.024)
    loop((0, .221, 0), XY, (.025, .024), .009, "bronze", 14)
    rod((-.033, .221, .002), (.037, .221, .002), .006, "ash", sides=8)


def key():
    loop((0, -.013, 0), XY, (.030, .028), .006, "bronze", 16)
    rod((0, .013, 0), (0, .134, 0), .008, "iron", sides=10)
    block((-.016, .118, 0), (.037, .028, .012), "iron", .003)
    block((-.030, .107, 0), (.009, .013, .012), "bronze", .002)
    loop((-.015, -.072, -.003), XY, (.018, .049), .004, "indigo", 12)


def pretzels():
    rod((.013, .034, 0), (-.022, -.065, 0), .006, "hemp")
    for x, y, z in ((-.031, -.074, 0), (-.101, -.120, -.013), (-.156, -.086, .016)):
        loop((x-.017, y, z), XY, (.026, .035), .008, "crust", 14)
        loop((x+.017, y, z), XY, (.026, .035), .008, "crust", 14)
        rod((x-.024, y-.020, z+.004), (x+.023, y+.020, z+.004), .007, "crust", sides=8)
        rod((x, y+.013, z+.008), (x+.003, y+.018, z+.008), .002, "cloth", sides=5)


def rule():
    for z, color in ((-.012, "blackwood"), (.012, "ash")):
        block((-.116, .007, z), (.316, .063, .023), color, .006)
    for x in (-.222, -.184, -.146, -.108, -.070, -.032):
        rod((x, .035, .023), (x+.006, .014, .025), .0022, "blackwood", sides=5)
    rod((-.242, .005, -.027), (-.242, .005, .029), .013, "bronze", sides=12)


def reed_mat():
    for i in range(13):
        x = -.218 + i*.019
        y = .112 - (i%3)*.008
        rod((x, -.082+(i%2)*.006, .006), (x+.012, y, -.006),
            .011, "reed" if i%4 else "hemp", tip=.006, sides=7)
    for y in (-.047, .026, .071):
        for i in range(12):
            x = -.227 + .019*i
            z = .014 if i%2 else .009
            rod((x, y, z), (x+.019, y, .023-z), .004, "indigo", sides=5)


def clay_handle():
    loop((-.014, -.044, -.008), XY, (.060, .070), .015, "pottery", 18)
    for y in (-.115, .022):
        block((-.041, y, -.008), (.060, .026, .038), "pottery", .007)


if __name__ == "__main__":
    mesh.DEST.mkdir(parents=True, exist_ok=True)
    for shape in (bell_rope, shuttle, pear, bowl, clapper, key, pretzels, rule, reed_mat, clay_handle):
        mesh.export(shape)
