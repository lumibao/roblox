#!/usr/bin/env python3
"""Geometry for OPEN LATE: AFTER HOURS.

One seamless world, thirteen named areas, no loading screens:

  01 entrance     02 sales floor   03 shelves      04 refrigerators
  05 checkout     06 food prep     07 stockroom    08 office
  09 cctv room    10 break room    11 parking lot  12 back alley
  13 secret room

Everything is built from parts here rather than dragged in Studio, so a fix is
a one-line change and a rebuild. Waypoints and station names are part of the
contract with the server: `CustomerService` walks to WP_* and
`EconomyService` looks up station parts by name and their `MoStation`
attribute. Rename one and you break the other, so the verifier checks them.
"""

import math

from rbxlx_core import Node, cf_euler

PALETTE = {
    "navy": (16, 24, 39),        # #101827 midnight navy
    "rain": (36, 59, 83),        # #243B53 wet concrete
    "cyan": (77, 208, 225),      # #4DD0E1 neon cyan
    "amber": (255, 196, 107),    # #FFC46B warm amber
    "purple": (166, 107, 221),   # #A66BDD mystery purple
    "silver": (170, 180, 195),   # #AAB4C3 fog silver
    "floor": (58, 66, 82),
    "wall": (44, 54, 70),
    "trim": (28, 34, 46),
    "glass": (150, 205, 225),
    "asphalt": (40, 43, 48),
}

AREAS = [
    ("01_Entrance", "Entrance", (-18, 20, -2, 42)),
    ("02_SalesFloor", "Sales Floor", (-60, -40, 10, 20)),
    ("03_Shelves", "Shelves", (-56, -34, 2, 16)),
    ("04_Refrigerators", "Refrigerators", (-60, -34, -50, -40)),
    ("05_Checkout", "Checkout", (10, 0, 52, 30)),
    ("06_FoodPrep", "Food Prep", (10, -40, 52, -2)),
    ("07_Stockroom", "Stockroom", (58, -40, 96, -6)),
    ("08_Office", "Office", (58, 6, 96, 40)),
    ("09_CCTVRoom", "CCTV Room", (58, 44, 96, 60)),
    ("10_BreakRoom", "Break Room", (-60, 26, -30, 52)),
    ("11_ParkingLot", "Parking Lot", (-60, 50, 40, 96)),
    ("12_BackAlley", "Back Alley", (-58, -78, 60, -46)),
    ("13_SecretRoom", "Secret Room", (100, 10, 124, 34)),
]

WAYPOINTS = {
    "WP_Spawn": (-8.0, 3.0, 84.0),
    "WP_Aisle": (-24.0, 3.0, -8.0),
    "WP_Queue": (32.0, 3.0, 6.0),
    "WP_Exit": (-8.0, 3.0, 88.0),
    "WP_Shelf1": (-48.0, 3.0, -24.0),
    "WP_Shelf2": (-36.0, 3.0, -24.0),
    "WP_Shelf3": (-24.0, 3.0, -24.0),
    "WP_Shelf4": (-12.0, 3.0, -24.0),
}

# Stations the server knows how to pay for. `kind` is what Materials.Look for in
# EconomyService.STATIONS; `name` is the part name the client sends back.
STATIONS = [
    ("Register_1", "register", (20.0, 3.0, 24.0), "Scan items", "Till"),
    ("Register_2", "register", (32.0, 3.0, 24.0), "Scan items", "Till"),
    ("Register_3", "register", (44.0, 3.0, 24.0), "Scan items", "Till"),
    ("Shelf_1", "shelf", (-48.0, 3.0, -18.0), "Restock", "Shelves"),
    ("Shelf_2", "shelf", (-36.0, 3.0, -18.0), "Restock", "Shelves"),
    ("Shelf_3", "shelf", (-24.0, 3.0, -18.0), "Restock", "Shelves"),
    ("Shelf_4", "shelf", (-12.0, 3.0, -18.0), "Restock", "Shelves"),
    ("Fridge_1", "fridge", (-55.0, 3.0, -20.0), "Restock fridge", "Drinks"),
    ("Fridge_2", "fridge", (-55.0, 3.0, 4.0), "Restock fridge", "Frozen"),
    ("Mop_1", "mop", (-6.0, 3.0, 30.0), "Clean floor", "Mop"),
    ("Trash_1", "trash", (52.0, 3.0, 8.0), "Empty bin", "Bins"),
    ("Cook_1", "cook", (30.0, 3.0, -20.0), "Make coffee", "Coffee machine"),
    ("CCTV_1", "cctv", (77.0, 3.0, 50.0), "Check cameras", "Cameras"),
    ("Door_1", "door", (-10.0, 3.0, 40.0), "Open door", "Front door"),
    ("Phone_1", "phone", (77.0, 3.0, 30.0), "Answer phone", "Phone"),
    ("Crate_1", "crate", (70.0, 3.0, -26.0), "Unload delivery", "Deliveries"),
    ("Repair_1", "repair", (-44.0, 3.0, 6.0), "Repair fridge", "Fridge panel"),
]

STORY_ITEMS = [
    ("Story_1", "receipt", (-24.0, 3.0, 18.0),
     "A receipt dated 1998. The cashier's name is yours.", "Receipt"),
    ("Story_2", "note", (66.0, 3.0, -30.0),
     "A note in the stockroom: \"do not count the aisles after 03:00\".", "Note"),
    ("Story_3", "delivery", (92.0, 3.0, 34.0),
     "A delivery log with one signature repeated down the page.", "Delivery log"),
    ("Story_4", "photo", (-46.0, 3.0, 40.0),
     "A photo of the break room. Someone is standing in the corner.", "Photo"),
    ("Story_5", "key", (110.0, 3.0, 20.0),
     "A key that fits a door that is not on any plan.", "Key"),
]


def make_helpers(df):
    def box(parent, name, size, pos, colour_key="wall", material="SmoothPlastic",
            transparency=0.0, reflectance=0.0, cangolf=True, attrs=None,
            rotation=(0.0, 0.0, 0.0)):
        colour = PALETTE[colour_key] if isinstance(colour_key, str) else colour_key
        return df.part(
            parent, name,
            size,
            cf_euler(pos[0], pos[1], pos[2], *rotation),
            colour,
            material,
            transparency=transparency,
            reflectance=reflectance,
            can_collide=cangolf,
            attrs=attrs,
        )

    def floor(parent, name, x0, z0, x1, z1, y=0.0, colour="floor", material="Concrete"):
        return box(
            parent, name,
            (abs(x1 - x0), 1.0, abs(z1 - z0)),
            ((x0 + x1) / 2.0, y - 0.5, (z0 + z1) / 2.0),
            colour, material,
        )

    def wall(parent, name, x0, z0, x1, z1, height=16.0, thickness=1.0,
             colour="wall", gap=None):
        """A straight wall from (x0,z0) to (x1,z1), optionally with one doorway.

        `gap` is (centre_fraction, width_studs); the wall is split around it so
        the room is genuinely walkable rather than visually divided.
        """
        horizontal = abs(x1 - x0) >= abs(z1 - z0)
        length = abs(x1 - x0) if horizontal else abs(z1 - z0)
        if length <= 0:
            return []
        if gap is None:
            spans = [(0.0, 1.0)]
        else:
            centre, width = gap
            half = min(0.45, (width / 2.0) / length)
            spans = [(0.0, max(0.0, centre - half)), (min(1.0, centre + half), 1.0)]
        parts = []
        for index, (start, end) in enumerate(spans):
            if end - start <= 0.001:
                continue
            seg_length = length * (end - start)
            if horizontal:
                centre_x = x0 + (x1 - x0) * ((start + end) / 2.0)
                pos = (centre_x, height / 2.0, z0)
                size = (seg_length, height, thickness)
            else:
                centre_z = z0 + (z1 - z0) * ((start + end) / 2.0)
                pos = (x0, height / 2.0, centre_z)
                size = (thickness, height, seg_length)
            parts.append(box(parent, f"{name}_{index}", size, pos, colour, "Concrete"))
        return parts

    def sign(parent, part, text, subtitle="", accent="cyan"):
        return df.billboard_tag(part, text, subtitle, PALETTE[accent])

    def neon(parent, name, size, pos, colour="cyan"):
        return box(parent, name, size, pos, colour, "Neon")

    def prompt(parent, part, action_text, object_text, station_name, station_kind=""):
        """A ProximityPrompt carrying the station name the server will look up.

        The client never decides what a prompt is worth: it reads the prompt's
        `MoStationName` attribute, sends that name, and the server finds the part
        itself.
        """
        node = Node("ProximityPrompt", df.next_ref())
        node.props.append(df.xml_str("Name", "Work"))
        node.props.append(df.xml_str("ActionText", action_text))
        node.props.append(df.xml_str("ObjectText", object_text))
        node.props.append(df.xml_float("MaxActivationDistance", 12.0))
        node.props.append(df.xml_float("HoldDuration", 0.0))
        node.props.append(df.xml_bool("RequiresLineOfSight", False))
        node.props.append(df.xml_token("Style", 1))
        node.props.append(df.xml_token("KeyboardKeyCode", 101))  # E
        # ClickablePrompt is what makes a prompt tappable on a phone; without it
        # the prompt is keyboard/controller only.
        node.props.append(df.xml_bool("ClickablePrompt", True))
        node.props.append(df.xml_attrs({"MoStationName": station_name,
                                        "MoStationKind": station_kind}))
        parent.add(node)
        return node

    return box, floor, wall, sign, neon, prompt


def build_customer_template(df, server_storage):
    """The NPC body CustomerService clones. It carries no scripts and no brain:
    the server owns its state, and a BillboardGui makes that state legible.

    It lives in ServerStorage/NPCTemplates, which is exactly where
    CustomerService.template() looks: a client can never clone it.
    """
    templates = df.folder(server_storage, "NPCTemplates")
    model = df.model(templates, "CustomerTemplate")
    model.props.append(df.xml_bool("Anchored", True))
    body = df.part(model, "Torso", (3.2, 3.6, 1.8), cf_euler(0, 4.0, 0), (128, 126, 138))
    head = df.part(model, "Head", (1.9, 1.9, 1.9), cf_euler(0, 6.7, 0), (150, 146, 156),
                   material="SmoothPlastic", shape="Ball")
    df.part(model, "LeftLeg", (1.3, 3.6, 1.4), cf_euler(-0.8, 2.1, 0), (92, 94, 106))
    df.part(model, "RightLeg", (1.3, 3.6, 1.4), cf_euler(0.8, 2.1, 0), (92, 94, 106))
    df.part(model, "LeftArm", (1.1, 3.4, 1.2), cf_euler(-2.1, 4.2, 0), (128, 126, 138))
    df.part(model, "RightArm", (1.1, 3.4, 1.2), cf_euler(2.1, 4.2, 0), (128, 126, 138))
    model.props.append(df.xml_ref("PrimaryPart", body.ref))
    label = df.billboard_tag(head, "Customer", "browsing", PALETTE["silver"])
    label.props.append(df.xml_str("Name", "CustomerLabel"))
    return model


def build_map(df, workspace):
    root = df.folder(workspace, "OpenLate", attrs={
        "PowerOn": True,
        "Weather": "clear",
        "FridgeBroken": False,
        "CctvAnomaly": False,
        "PhoneRinging": False,
        "Inspection": False,
        "DeliveryMissing": False,
        "StrangeCustomer": False,
    })
    box, floor, wall, sign, neon, prompt = make_helpers(df)

    structure = df.folder(root, "Structure")
    fixtures = df.folder(root, "Fixtures")
    stations = df.folder(root, "Stations")
    # StoreLayout is the folder CustomerService reads waypoints from and spawns
    # NPCs into. The nesting is part of the contract, not decoration.
    store_layout = df.folder(root, "StoreLayout")
    waypoints = df.folder(store_layout, "Waypoints")
    df.folder(store_layout, "Customers")
    lights = df.folder(root, "Lights")
    areas = df.folder(root, "Areas")

    # ---------------------------------------------------------- ground ------
    floor(structure, "Ground", -70, -90, 136, 110, y=0.0, colour="asphalt", material="Pavement")

    # Every area gets its own slab, named and attributed, so a designer can find
    # it in Explorer and the verifier can prove all thirteen exist.
    for folder_name, label, (x0, z0, x1, z1) in AREAS:
        slab = floor(structure, folder_name, x0, z0, x1, z1, y=0.4,
                     colour="floor", material="CeramicTiles")
        slab.props.append(df.xml_attrs({"MoArea": folder_name, "MoAreaLabel": label}))
        marker = df.folder(areas, folder_name, attrs={"MoAreaLabel": label})

    # ----------------------------------------------------------- shell ------
    wall(structure, "Wall_North", -60, -40, 96, -40, gap=(0.86, 10))     # stockroom back door
    wall(structure, "Wall_South", -60, 52, 96, 52, gap=(0.30, 10))       # entrance doors
    wall(structure, "Wall_West", -60, -40, -60, 52, gap=(0.78, 8))       # break room window door
    wall(structure, "Wall_East", 96, -40, 96, 60, gap=(0.42, 8))         # office side door

    # Interior partitions. Sales floor is open plan; the back of house is not.
    wall(structure, "Wall_Checkout", 10, 0, 10, 30, gap=(0.5, 12))
    wall(structure, "Wall_SalesBack", -60, 20, 10, 20, gap=(0.62, 10))
    wall(structure, "Wall_FoodPrep", 10, -2, 52, -2, gap=(0.35, 10))
    wall(structure, "Wall_RearSpine", 52, -40, 52, 30, gap=(0.5, 10))
    wall(structure, "Wall_StockFront", 58, -6, 96, -6, gap=(0.25, 10))
    wall(structure, "Wall_OfficeBack", 58, 40, 96, 40, gap=(0.6, 9))
    wall(structure, "Wall_CCTV", 58, 44, 58, 60, gap=(0.5, 8))
    wall(structure, "Wall_Break", -30, 26, -30, 52, gap=(0.5, 9))
    wall(structure, "Wall_Secret", 96, 10, 96, 34, gap=(0.5, 7))

    # ------------------------------------------------------- sales floor ----
    for index in range(4):
        x = -48.0 + index * 12.0
        box(fixtures, f"Aisle_{index + 1}", (3.0, 5.0, 30.0), (x, 2.9, -4.0),
            "rain", "Metal")
        box(fixtures, f"Aisle_{index + 1}_Stock", (2.4, 1.2, 28.0), (x, 5.4, -4.0),
            "amber", "Fabric")
        neon(fixtures, f"Aisle_{index + 1}_Strip", (2.0, 0.2, 28.0), (x, 6.1, -4.0))

    box(fixtures, "FreezerRun", (8.0, 9.0, 54.0), (-56.0, 4.9, -8.0), "rain", "Metal")
    for index in range(5):
        box(fixtures, f"FridgeDoor_{index + 1}", (0.6, 6.0, 9.0),
            (-51.6, 5.0, -32.0 + index * 11.0), "glass", "Glass", transparency=0.45,
            reflectance=0.25)
        neon(fixtures, f"FridgeLight_{index + 1}", (0.5, 0.3, 8.0),
             (-51.2, 8.4, -32.0 + index * 11.0), "cyan")

    # ------------------------------------------------------------ entrance --
    box(fixtures, "WelcomeMat", (14.0, 0.2, 8.0), (-10.0, 0.6, 32.0), "rain", "Fabric")
    for side in (-1, 1):
        box(fixtures, "DoorLeaf_" + ("L" if side < 0 else "R"), (6.0, 10.0, 0.4),
            (-10.0 + side * 3.2, 5.4, 40.0), "glass", "Glass", transparency=0.55,
            reflectance=0.3)
    storefront = box(fixtures, "Storefront", (34.0, 6.0, 1.0), (-10.0, 18.0, 40.0),
                     "navy", "SmoothPlastic")
    sign(fixtures, storefront, "OPEN LATE", "after hours — please come in", "cyan")
    neon(fixtures, "StorefrontCyan", (30.0, 0.4, 0.6), (-10.0, 14.8, 39.4), "cyan")
    neon(fixtures, "StorefrontAmber", (22.0, 0.3, 0.5), (-10.0, 21.4, 39.4), "amber")

    # ------------------------------------------------------------ checkout --
    for index, x in enumerate((20.0, 32.0, 44.0)):
        box(fixtures, f"Till_{index + 1}", (8.0, 4.2, 4.0), (x, 2.6, 24.0), "rain", "Metal")
        box(fixtures, f"Till_{index + 1}_Screen", (2.4, 1.6, 0.4), (x, 4.3, 22.6), "cyan", "Neon")
        box(fixtures, f"BagStand_{index + 1}", (2.0, 2.8, 2.0), (x + 3.0, 2.0, 26.4),
            "amber", "Fabric")

    # ----------------------------------------------------------- food prep --
    box(fixtures, "PrepCounter", (26.0, 4.0, 8.0), (30.0, 2.6, -24.0), "silver", "Metal")
    box(fixtures, "CoffeeMachine", (5.0, 5.0, 4.0), (30.0, 6.6, -20.0), "navy", "Metal")
    neon(fixtures, "CoffeeGlow", (4.0, 0.3, 3.0), (30.0, 9.2, -20.0), "amber")
    box(fixtures, "Fryer", (8.0, 4.4, 5.0), (42.0, 3.0, -24.0), "silver", "CorrodedMetal")

    # ----------------------------------------------------------- stockroom --
    for row in range(3):
        box(fixtures, f"Crate_{row + 1}", (10.0, 6.0, 10.0), (66.0 + row * 12.0, 3.6, -26.0),
            "rain", "Wood")
        box(fixtures, f"Crate_{row + 1}_Top", (9.0, 1.0, 9.0), (66.0 + row * 12.0, 7.4, -26.0),
            "amber", "Fabric")
    box(fixtures, "HandTruck", (2.0, 6.0, 4.0), (62.0, 3.6, -12.0), "amber", "Metal")

    # --------------------------------------------------------------- office --
    box(fixtures, "Desk", (14.0, 1.0, 8.0), (77.0, 3.2, 30.0), "rain", "Wood")
    box(fixtures, "DeskLegs", (12.0, 3.0, 6.0), (77.0, 1.6, 30.0), "trim", "Metal")
    box(fixtures, "OfficeChair", (3.0, 4.0, 3.0), (77.0, 2.4, 36.0), "navy", "Fabric")
    box(fixtures, "FilingCabinet", (6.0, 8.0, 4.0), (92.0, 4.6, 14.0), "trim", "Metal")
    neon(fixtures, "OfficeLamp", (2.0, 0.4, 2.0), (77.0, 9.6, 30.0), "amber")

    # ----------------------------------------------------------- cctv room --
    box(fixtures, "MonitorWall", (20.0, 10.0, 1.4), (77.0, 7.0, 58.0), "trim", "Metal")
    for index in range(6):
        box(fixtures, f"Monitor_{index + 1}", (5.4, 3.4, 0.3),
            (69.0 + (index % 3) * 6.4, 9.4 - (index // 3) * 4.0, 57.2), "cyan", "Neon",
            transparency=0.15)
    box(fixtures, "CCTVDesk", (16.0, 1.0, 5.0), (77.0, 3.2, 50.0), "rain", "Wood")

    # ---------------------------------------------------------- break room --
    box(fixtures, "BreakTable", (12.0, 1.0, 6.0), (-46.0, 3.2, 38.0), "rain", "Wood")
    for dx, dz in ((-4, -2), (4, -2), (-4, 2), (4, 2)):
        box(fixtures, "BreakChair", (2.4, 3.4, 2.4), (-46.0 + dx, 2.0, 38.0 + dz),
            "navy", "Fabric")
    box(fixtures, "Locker", (7.0, 10.0, 3.0), (-34.0, 5.6, 30.0), "trim", "Metal")
    neon(fixtures, "BreakLamp", (6.0, 0.3, 3.0), (-46.0, 8.4, 38.0), "amber")

    # --------------------------------------------------------- parking lot --
    for index in range(6):
        box(fixtures, f"ParkingStripe_{index + 1}", (0.5, 0.2, 14.0),
            (-50.0 + index * 14.0, 0.5, 70.0), "silver", "SmoothPlastic")
    box(fixtures, "Car_1", (10.0, 4.0, 18.0), (-36.0, 2.6, 70.0), "navy", "Metal")
    box(fixtures, "Car_1_Cabin", (8.0, 3.0, 8.0), (-36.0, 5.4, 66.0), "rain", "Glass",
        transparency=0.35)
    box(fixtures, "Car_2", (10.0, 4.0, 18.0), (6.0, 2.6, 70.0), "rain", "Metal")
    box(fixtures, "Car_2_Cabin", (8.0, 3.0, 8.0), (6.0, 5.4, 66.0), "navy", "Glass",
        transparency=0.35)
    lamp = box(fixtures, "LotLampPost", (1.0, 22.0, 1.0), (-8.0, 11.4, 60.0), "trim", "Metal")
    box(fixtures, "LotLampHead", (6.0, 1.0, 2.0), (-8.0, 22.0, 58.0), "amber", "Neon")
    light = df.point_light(lights, PALETTE["amber"], 2.2, 60.0, True, "LotLight")
    light.props.append(df.xml_cf("CFrame", cf_euler(-8.0, 21.0, 58.0)))
    box(fixtures, "Dumpster", (8.0, 5.0, 5.0), (-34.0, 3.1, -58.0), "rain", "CorrodedMetal")

    # --------------------------------------------------------- back alley ----
    for index in range(3):
        box(fixtures, f"AlleyBin_{index + 1}", (4.0, 5.0, 4.0),
            (-40.0 + index * 10.0, 3.1, -70.0), "trim", "CorrodedMetal")
    box(fixtures, "AlleyDoor", (6.0, 11.0, 0.5), (66.0, 5.9, -46.0), "trim", "Metal")
    neon(fixtures, "AlleySign", (8.0, 1.0, 0.4), (66.0, 12.6, -46.0), "purple")

    # --------------------------------------------------------- secret room --
    box(fixtures, "SecretPanel", (0.6, 10.0, 7.0), (96.0, 5.4, 22.0), "trim", "Metal")
    box(fixtures, "SecretTable", (10.0, 1.0, 6.0), (110.0, 3.2, 22.0), "rain", "Wood")
    box(fixtures, "SecretTerminal", (4.0, 4.0, 2.0), (110.0, 5.6, 22.0), "purple", "Neon")
    for index in range(4):
        box(fixtures, f"SecretReel_{index + 1}", (2.0, 2.0, 2.0),
            (104.0 + index * 4.0, 7.4, 30.0), "purple", "Metal")
    neon(fixtures, "SecretGlow", (18.0, 0.4, 18.0), (110.0, 9.4, 22.0), "purple")

    # ------------------------------------------------------------ stations --
    for name, kind, position, action_text, object_text in STATIONS:
        size = (4.0, 4.0, 4.0) if kind == "register" else (3.0, 3.0, 3.0)
        if kind in ("door", "cctv", "phone"):
            size = (2.0, 3.0, 2.0)
        station = box(stations, name, size, position, "cyan", "Neon", transparency=0.55,
                      cangolf=False, attrs={"MoStation": kind})
        prompt(stations, station, action_text, object_text, name, kind)

    for name, kind, position, text, object_text in STORY_ITEMS:
        item = box(stations, name, (1.6, 1.6, 0.4), position, "purple", "Neon",
                   transparency=0.25, cangolf=False,
                   attrs={"MoStation": "story", "MoStoryId": kind, "MoStoryText": text})
        prompt(stations, item, "Pick up", object_text, name, "story")

    # ---------------------------------------------------------- art pass ----
    props = df.folder(root, "Props")

    # Merchandise: small, varied boxes sitting on each aisle run. The variation is
    # deterministic (index-based) so a rebuild produces the same store, not a new
    # random one every time.
    product_colours = ["amber", "cyan", "silver", "rain", "purple"]
    for aisle in range(4):
        base_x = -48.0 + aisle * 12.0
        for slot in range(6):
            z = -30.0 + slot * 5.2 + (aisle % 2) * 0.7
            width = 1.1 + ((aisle + slot) % 3) * 0.25
            height = 1.0 + ((aisle * 2 + slot) % 4) * 0.18
            colour = product_colours[(aisle * 3 + slot) % len(product_colours)]
            box(props, "Product_%d_%d" % (aisle + 1, slot + 1),
                (width, height, 1.4), (base_x + 0.4, 5.2 + height / 2.0, z),
                colour, "Fabric")

    # Paper and imperfection: receipts, a floor spill, a scuffed tile.
    for index in range(7):
        box(props, "Receipt_%d" % (index + 1), (0.9, 0.05, 1.6),
            (18.0 + (index % 3) * 12.0, 0.46, 10.0 + (index // 3) * 5.0),
            (222, 220, 210), "SmoothPlastic", transparency=0.05,
            rotation=(0.0, (index * 0.7) % 3.1, 0.0))
    box(props, "Spill", (3.4, 0.05, 2.6), (-18.0, 0.47, 6.0), (36, 40, 48),
        "SmoothPlastic", transparency=0.35, rotation=(0.0, 0.4, 0.0))
    box(props, "Scuff", (2.0, 0.04, 1.2), (24.0, 0.46, 30.0), (30, 34, 42),
        "Concrete", transparency=0.2, rotation=(0.0, 1.1, 0.0))

    # Store notices and a staff rota on the back wall — readable, small, and the
    # kind of thing a real shop accumulates.
    for index, (title, blurb, pos) in enumerate((
        ("NOTICE", "No smoking behind the counter", (-30.0, 11.0, 19.6)),
        ("ROTA", "Week 51 — ask for swaps", (6.0, 11.0, 19.6)),
        ("STAFF ONLY", "Stockroom beyond this point", (54.0, 11.0, -5.4)),
    )):
        panel = box(props, "Notice_%d" % (index + 1), (5.0, 3.2, 0.2), pos,
                    (226, 222, 208), "SmoothPlastic")
        sign(props, panel, title, blurb, "amber")

    # Checkout dressing: scanner light, cash drawer, receipt printer.
    for index, x in enumerate((20.0, 32.0, 44.0)):
        box(props, "ScannerLight_%d" % (index + 1), (1.6, 0.3, 0.6), (x, 4.6, 22.2),
            "cyan", "Neon", attrs={"MoAnim": "scanner"})
        box(props, "Drawer_%d" % (index + 1), (5.0, 1.0, 3.0), (x, 2.2, 26.0),
            "silver", "Metal", attrs={"MoAnim": "drawer"})
        box(props, "ReceiptPrinter_%d" % (index + 1), (2.4, 1.4, 2.0), (x + 3.4, 4.6, 22.4),
            (222, 220, 210), "SmoothPlastic", attrs={"MoAnim": "printer"})

    # Fridge doors and their interior lights are separate parts so the client can
    # swing the door and switch the light without touching the fridge body.
    for index in range(5):
        z = -32.0 + index * 11.0
        box(props, "FridgeDoor_%d" % (index + 1), (0.5, 6.0, 8.6),
            (-51.5, 5.0, z), "glass", "Glass", transparency=0.45, reflectance=0.3,
            attrs={"MoAnim": "fridge_door"})
        box(props, "FridgeGlow_%d" % (index + 1), (0.3, 5.4, 8.0),
            (-52.0, 5.0, z), "cyan", "Neon", transparency=0.6,
            attrs={"MoAnim": "fridge_light"})

    # Automatic entrance doors (two leaves) and the front-door chime point.
    for side in (-1, 1):
        box(props, "AutoDoor_%s" % ("L" if side < 0 else "R"), (5.6, 9.6, 0.3),
            (-10.0 + side * 3.0, 5.2, 40.0), "glass", "Glass", transparency=0.55,
            reflectance=0.35, attrs={"MoAnim": "auto_door"})

    # Cameras, a wall clock with separate hands, and ceiling fixtures the blackout
    # can visibly switch off.
    for index, (x, y, z, yaw) in enumerate((
        (-44.0, 13.2, -30.0, 0.6), (30.0, 13.2, 26.0, 2.4), (77.0, 12.4, 12.0, 3.9),
    )):
        mount = box(props, "CameraMount_%d" % (index + 1), (1.2, 0.8, 1.2), (x, y, z),
                    "trim", "Metal")
        box(props, "Camera_%d" % (index + 1), (1.0, 0.8, 2.4), (x, y - 0.4, z - 0.8),
            "navy", "Metal", rotation=(0.0, yaw, 0.0), attrs={"MoAnim": "camera"})
        neon(props, "CameraLed_%d" % (index + 1), (0.2, 0.2, 0.2), (x, y - 0.1, z - 1.6),
             "cyan")

    clock_face = box(props, "ClockFace", (6.0, 6.0, 0.3), (0.0, 11.6, 18.6),
                     (238, 232, 216), "SmoothPlastic", rotation=(0.0, 0.0, 0.0))
    box(props, "ClockHand_Hour", (1.6, 0.18, 0.1), (0.0, 11.6, 18.2),
        "navy", "SmoothPlastic", rotation=(0.0, 0.0, 0.8), attrs={"MoAnim": "clock_hour"})
    box(props, "ClockHand_Minute", (2.4, 0.14, 0.1), (0.0, 11.6, 18.0),
        "navy", "SmoothPlastic", rotation=(0.0, 0.0, 2.1), attrs={"MoAnim": "clock_minute"})
    neon(props, "ClockPin", (0.3, 0.3, 0.3), (0.0, 11.6, 17.9), "amber")

    for index, (x, z) in enumerate(((-40.0, 0.0), (-10.0, 8.0), (20.0, -14.0), (30.0, 16.0))):
        box(props, "CeilingFixture_%d" % (index + 1), (3.0, 0.4, 8.0), (x, 15.4, z),
            "silver", "Metal", attrs={"MoAnim": "ceiling_light"})
        neon(props, "CeilingTube_%d" % (index + 1), (2.2, 0.2, 7.0), (x, 15.1, z),
             "cyan")

    # ------------------------------------------------------- outside the store --
    # Wet lot: puddles that catch the streetlights, and painted markings.
    for index in range(9):
        x = -52.0 + (index % 5) * 18.0
        z = 56.0 + (index // 5) * 16.0
        box(props, "Puddle_%d" % (index + 1), (7.0, 0.06, 5.0), (x, 0.1, z),
            (26, 40, 54), "Glass", transparency=0.55, reflectance=0.45,
            rotation=(0.0, index * 0.5, 0.0))

    for index, (x, z) in enumerate(((-46.0, 52.0), (2.0, 52.0), (-30.0, 92.0), (20.0, 92.0))):
        pole = box(props, "StreetLight_%d" % (index + 1), (0.8, 24.0, 0.8), (x, 12.4, z),
                   "trim", "Metal")
        box(props, "StreetLightHead_%d" % (index + 1), (4.0, 0.8, 1.6), (x, 24.2, z - 1.2),
            "amber", "Neon", attrs={"MoAnim": "street_light"})
        light = df.point_light(lights, PALETTE["amber"], 1.8, 52.0, True,
                               "StreetLight_%d" % (index + 1))
        light.props.append(df.xml_cf("CFrame", cf_euler(x, 23.0, z - 1.2)))

    # Utility poles and sagging cable: two poles, one cable, cheap and convincing.
    for index, x in enumerate((-58.0, -20.0)):
        box(props, "UtilityPole_%d" % (index + 1), (1.2, 30.0, 1.2), (x, 15.4, 100.0),
            "trim", "Wood")
        box(props, "UtilityArm_%d" % (index + 1), (7.0, 0.5, 0.5), (x, 27.0, 100.0),
            "trim", "Wood")
    box(props, "Cable", (40.0, 0.2, 0.2), (-39.0, 26.4, 100.0), (24, 26, 30),
        "SmoothPlastic", rotation=(0.0, 0.0, 0.03))

    # A building across the road with lit windows: the store is on a street, not
    # floating in an empty baseplate.
    block = box(props, "ApartmentBlock", (80.0, 54.0, 14.0), (-10.0, 27.0, 116.0),
                (22, 26, 36), "Concrete")
    for row in range(5):
        for column in range(9):
            lit = (row * 9 + column) % 4 != 0
            box(props, "Window_%d_%d" % (row + 1, column + 1), (3.4, 2.6, 0.2),
                (-44.0 + column * 8.0, 8.0 + row * 9.0, 108.8),
                "amber" if lit else "rain", "Neon" if lit else "Glass",
                transparency=0.25 if lit else 0.6)

    for index in range(5):
        box(props, "TrafficGlow_%d" % (index + 1), (6.0, 0.5, 0.5), (-50.0 + index * 22.0, 1.4, 104.0),
            "amber", "Neon" if index % 2 == 0 else "SmoothPlastic", transparency=0.35)

    # ----------------------------------------------------------- waypoints --
    for name, position in WAYPOINTS.items():
        box(waypoints, name, (2.0, 2.0, 2.0), position, "cyan", "SmoothPlastic",
            transparency=1.0, cangolf=False)

    # -------------------------------------------------------------- lights --
    for name, position, colour, brightness, reach in (
        ("Ceiling_Cyan_A", (-40.0, 13.0, 0.0), "cyan", 1.6, 46.0),
        ("Ceiling_Cyan_B", (-40.0, 13.0, -26.0), "cyan", 1.4, 40.0),
        ("Ceiling_Amber_A", (-10.0, 13.0, 28.0), "amber", 1.8, 34.0),
        ("Ceiling_Amber_B", (30.0, 13.0, 26.0), "amber", 1.7, 34.0),
        ("Ceiling_Amber_C", (30.0, 13.0, -20.0), "amber", 1.5, 30.0),
        ("Ceiling_Silver_A", (77.0, 13.0, 20.0), "silver", 1.3, 32.0),
        ("Ceiling_Silver_B", (77.0, 13.0, -25.0), "silver", 1.2, 30.0),
        ("Ceiling_Purple_A", (77.0, 13.0, 52.0), "purple", 1.2, 26.0),
    ):
        node = df.point_light(lights, PALETTE[colour], brightness, reach, True, name)
        node.props.append(df.xml_cf("CFrame", cf_euler(*position)))

    # --------------------------------------------------------- jail pillar --
    # One part the server can use as a reliable world reference, and a place to
    # hang the "the store is open" state for anything that needs it.
    anchor = box(structure, "WorldOrigin", (2.0, 2.0, 2.0), (0.0, 800.0, 0.0),
                 "navy", "SmoothPlastic", cangolf=False, transparency=1.0)

    return root


def counts():
    return {
        "areas": len(AREAS),
        "stations": len(STATIONS),
        "story": len(STORY_ITEMS),
        "waypoints": len(WAYPOINTS),
    }
