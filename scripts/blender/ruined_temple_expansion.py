"""New architecture and placement for the ruined temple's outer courts."""
import math


def define_modules(Geometry, add_module, roof, blockout):
    stele = Geometry()
    stele.box((0,0,.11),(1.14,.66,.22),"stone",.09,collision=True)
    stele.box((0,0,.26),(.87,.43,.17),"stone",.065)
    stele.box((0,0,1.01),(.64,.25,1.38),"stone",.075,collision=True)
    stele.tube([((0,0,1.72),.32),((0,0,1.81),.21),((0,0,1.92),.09)],"stone",6)
    if not blockout:
        for side in (-1,1):
            for x in (-.18,0,.18):
                for row in range(6):
                    if (row + round(x*10)) % 4 != 0:
                        stele.box((x,side*.128,.64+.157*row),(.06,.012,.072),"damp",.012)
    add_module("temple_stele", stele)

    spirit_wall = Geometry()
    spirit_wall.box((0,0,.22),(3.33,.84,.44),"stone",.073,collision=True)
    spirit_wall.box((0,0,1.14),(2.94,.41,1.76),"brick",.066,collision=True)
    spirit_wall.box((0,-.23,1.20),(2.51,.07,1.28),"lime",.14)
    for x in (-.90,-.65,-.40,.40,.65,.90):
        spirit_wall.box((x,-.278,1.22),(.12,.07,1.1),"stone",.025)
    for x in (-1.24,1.24):
        spirit_wall.box((x,0,1.18),(.27,.55,1.74),"stone",.045)
    add_module("temple_spirit_screen", spirit_wall)
    add_module("temple_screen_coping", roof(3.57,1.13,2.02,.42))

    canopy = Geometry()
    ruin = Geometry()
    for piece in (canopy,ruin):
        piece.box((0,0,.08),(2.99,2.05,.16),"stone",.065)
        piece.box((-1.29,.82,1.18),(.26,.27,2.31),"red",.045,collision=True)
        piece.box((-1.29,-.82,1.18),(.26,.27,2.31),"red",.045,collision=True)
    for y in (-.82,.82):
        canopy.box((0,y,2.32),(3.05,.2,.21),"wood",.026)
    ruin.beam((-1.28,-.82,2.31),(-.38,-.82,2.07),.11,"wood",5)
    ruin.beam((-1.28,.82,2.34),(-.22,.88,2.45),.11,"wood",5)
    ruin.beam((-.77,-.22,.14),(1.14,-.73,.28),.11,"wood",5)
    ruin.beam((.41,-.65,.14),(.56,.82,.35),.077,"red",5)
    count = 4 if blockout else 12
    for col in range(count):
        x0,x1 = -1.5+3*col/count, -1.5+3*(col+1)/count
        for y0,y1 in ((-1.18,-.6),(-.6,0),(0,.60),(.60,1.18)):
            def z(y):
                return 2.91-.49*(abs(y)/1.18)**.72
            canopy.panel([(x0,y0,z(y0)),(x1,y0,z(y0)),(x1,y1,z(y1)),(x0,y1,z(y1))],.09,"tile")
            if not blockout:
                canopy.beam((x0,y0,z(y0)+.02),(x0,y1,z(y1)+.02),.029,"tile",5)
    add_module("temple_cloister_bay", canopy)
    add_module("temple_cloister_ruin", ruin)

    arch = Geometry()
    arch.box((0,0,.07),(2.98,1.78,.14),"stone",.07)
    for side in (-1,1):
        for row in range(5):
            arch.box((side*1.28,0,.17+.234*row),(.43,.49,.228),"stone",.028)
        arch.boxes.append({"center":[side*1.28,0,.68],"size":[.43,.49,1.35],"yaw":0})
    spring = 1.23
    for j in range(11):
        a,b = j*math.pi/11+.012,(j+1)*math.pi/11-.012
        edge = [(r*math.cos(angle),spring+r*math.sin(angle))
                for r,angle in ((.98,a),(1.32,a),(1.32,b),(.98,b))]
        verts = [(x,y,z) for y in (-.24,.24) for x,z in edge]
        arch.solid(verts,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],"stone")
    add_module("temple_stone_arcade", arch)

    doorway = Geometry()
    for x in (-1.30,1.30):
        doorway.box((x,0,.11),(.47,.54,.22),"stone",.057,collision=True)
        doorway.box((x,0,1.24),(.35,.42,2.17),"red",.04,collision=True)
    doorway.box((0,0,2.35),(3.03,.36,.24),"wood",.035)
    add_module("temple_side_doorway", doorway)
    add_module("temple_side_doorway_roof", roof(3.28,1.78,2.43,.63))

    for variant in ("short","tall"):
        fig = Geometry()
        z = 0.92 if variant == "short" else 1.27
        fig.tube([((0,0,-.03),.37),((.09,0,z),.22),((-.14,.07,2.32),.16),((-.31,.28,3.47),.07)],"wood",7)
        branches = [((-.14,.07,2.05),(-.81,.4,3.15)), ((.02,.07,z+0.3),(1.10,-.4,2.86)),
                    ((-.20,.10,2.22),(.42,.75,3.41)), ((-.19,.16,2.73),(-.53,-.44,3.65))]
        for a,b in branches:
            fig.tube([(a,.13),(b,.033)],"wood",5)
        for i,(x,y,h) in enumerate(((-.46,.13,3.54),(.64,-.38,3.16),(.49,.69,3.62),(-1.03,.51,3.17),
                                         (.05,-.39,3.86),(.07,.74,3.87),(-.78,-.48,3.81),(.96,-.68,3.25))):
            radius = .60 + (i%3)*.12
            fig.tube([((x,y,h-.45),radius*.34),((x+.12,y,h),radius),((x-.10,y+.09,h+.46),radius*.32)],
                     "moss" if i%3 else "grass",7)
        if variant == "tall":
            fig.verts = [(x*.96,y*.93,z*1.18) for x,y,z in fig.verts]
        fig.boxes.append({"center":[0,0,.9],"size":[.56,.57,1.8],"yaw":0})
        add_module(f"temple_rear_tree_{variant}", fig)

    bell = Geometry()
    bell.ring([(.24,2.61),(.44,2.57),(.54,2.34),(.61,1.93),(.82,1.51),
               (.82,1.43),(.71,1.43),(.56,1.87),(.47,2.31),(.35,2.48),(.22,2.53)],"bronze",14)
    for side in (-1,1):
        bell.tube([((side*.14,0,2.54),.055),((side*.14,0,2.72),.05),((0,0,2.79),.048)],"bronze",7)
    bell.beam((0,0,2.77),(0,0,3.31),.043,"wood",6)
    bell.beam((-.92,-.85,1.80),(.86,-.97,1.77),.11,"wood",7)
    for x in (-.66,.66):
        bell.beam((x,-.86,1.78),(x,-.86,3.25),.025,"wood",5)
    bell.boxes.append({"center":[0,0,1.97],"size":[1.48,1.48,1.04],"yaw":0})
    add_module("temple_bronze_bell", bell)
    pavilion = Geometry()
    pavilion.box((0,0,.116),(4.98,4.75,.233),"stone",.09)
    pavilion.ramps.append({"width":4.60,"y0":-2.66,"y1":-2.24,"z0":.01,"z1":.23})
    pavilion.boxes.append({"center":[0,.066,.117],"size":[4.85,4.63,.234],"yaw":0})
    for x in (-1.93,1.93):
        for y in (-1.91,1.91):
            pavilion.box((x,y,.30),(.53,.53,.20),"stone",.052)
            pavilion.box((x,y,1.83),(.32,.35,2.98),"red",.046,collision=True)
        pavilion.box((x,0,3.37),(.24,4.53,.23),"wood",.035)
    for y in (-1.93,0,1.93):
        pavilion.box((0,y,3.39),(4.53,.22,.24),"red",.029)
    pavilion.box((0,-2.39,.10),(4.65,.28,.20),"stone",.055)
    add_module("temple_bell_pavilion", pavilion)
    add_module("temple_bell_roof", roof(5.54,5.20,3.43,1.32))

    upper = Geometry()
    upper.box((0,0,3.09),(6.28,4.66,.29),"stone",.085)
    upper.box((0,0,3.98),(5.62,4.07,1.57),"red",.095)
    for y in (-2.12,2.12):
        upper.box((0,y,4.19),(5.43,.20,.87),"wood",.037)
        for x in (-2.37,-1.2,0,1.2,2.37):
            upper.box((x,y,4.17),(.15,.27,.85),"red",.023)
        for i in range(23):
            x = (i-11)*.232
            upper.box((x,y*1.045,4.20),(.048,.064,.75),"red")
        upper.box((0,y,4.66),(6.17,.24,.15),"wood",.028)
    add_module("temple_archive_upper", upper)
    add_module("temple_archive_lower_roof", roof(11.03,7.49,2.99,.62))
    add_module("temple_archive_upper_roof", roof(7.08,5.19,4.81,1.21))
    shelf = Geometry()
    for x in (-.78,.78):
        shelf.box((x,0,1.02),(.125,.47,2.04),"red",.02)
    for z in (.17,.66,1.17,1.67,2.03):
        shelf.box((0,0,z),(1.70,.50,.10),"wood",.025)
    for x,z,w in ((-.43,.24,.47),(.42,1.25,.42),(-.15,1.75,.83),(.44,.75,.33)):
        shelf.box((x,-.018,z+.12),(w,.36,.24),"wood",.022)
        shelf.box((x,-.213,z+.12),(w*.41,.022,.072),"plaster",.01)
    shelf.boxes.append({"center":[0,0,1.04],"size":[1.7,.50,2.08],"yaw":0})
    add_module("temple_scroll_shelf", shelf)

    basin = Geometry()
    basin.box((0,0,.19),(2.31,1.32,.38),"stone",.15,collision=True)
    for side in (-1,1):
        basin.box((side*1.06,0,.44),(.21,1.31,.23),"stone",.045)
        basin.box((0,side*.56,.44),(2.05,.20,.23),"stone",.05)
    basin.box((0,0,.38),(1.92,1.01,.022),"water",.065)
    basin.boxes.append({"center":[0,0,.31],"size":[2.3,1.33,.58],"yaw":0})
    add_module("temple_water_basin", basin)


def layout(place):
    for side in (-1,1):
        for y in range(-25,27,3):
            place("temple_wall_broken_3m" if y in {-16,11,20} else "temple_wall_3m", side*22.36, y, yaw=math.pi/2)
        place("temple_wall_pier",side*22.36,26.48,yaw=math.pi/2)
        for x in (4.36,7.36,10.36,13.36,16.36,19.36):
            place("temple_wall_3m",side*x,-26.5)
        for x in (21.32,22.25):
            place("temple_wall_pier",side*x,-26.5)
        for x in (12.36,15.36,18.36,21.36):
            place("temple_wall_3m",side*x,-11.84)
        for x in (12.38,21.22):
            place("temple_wall_broken_3m" if side == -1 else "temple_wall_3m",side*x,12.15)
        for x in (1.48,2.70):
            for y in (-.96,.95):
                place("temple_gate_post",side*x,-26.5+y)
        place("temple_door_wing",side*1.096,-25.94,0,side*.96)
    for x in range(-21,22,3):
        place("temple_wall_3m",x,26.98)
    place("temple_gate_beams",0,-26.5)
    place("temple_gate_roof",0,-26.5)

    for x,y,yaw in ((-10.88,-4.35,math.pi/2),(10.88,-4.35,math.pi/2),(-6,12.15,0),(6,12.15,0)):
        place("temple_side_doorway",x,y,yaw=yaw)
        place("temple_side_doorway_roof",x,y,yaw=yaw)

    place("temple_spirit_screen",5.45,-18.25)
    place("temple_screen_coping",5.45,-18.25)
    place("temple_water_basin",-6.55,-18.54)
    place("temple_old_tree",12.57,-18.57,yaw=2.08)
    for name,x,y in (("short",-9.9,-21.2),("tall",-16.35,21.71),("short",16.5,22.26),("tall",12.06,23.95)):
        place(f"temple_rear_tree_{name}",x,y,yaw=x*.58)
    for x in (-2.74,2.74):
        place("temple_stone_lantern",x,-22.34)
        place("temple_stone_lantern",x,16.46)
    for x,y in ((-15.0,-3.32),(-18.58,-1.24),(-14.1,3.24),(-17.4,5.55),(-19.94,3.45),(-17.16,1.13)):
        place("temple_stele",x,y,yaw=.10*x)
    for side in (-1,1):
        for i,y in enumerate(range(-8,11,3)):
            intact = side == 1 and i not in {2,5}
            bay = "temple_cloister_bay" if intact else "temple_cloister_ruin"
            if side == -1 and i not in {1,5}:
                bay = "temple_stone_arcade"
            place(bay,side*20.39,y,yaw=side*math.pi/2)
            if not intact:
                place("temple_rubble",side*20.1,y+.67,yaw=i*.58)
        # End posts complete the repetitive bays.
        place("temple_gate_post", side*20.39-.82,11.4)
        place("temple_gate_post", side*20.39+.82,11.4)
    place("temple_bell_pavilion",15.77,1.7)
    place("temple_bell_roof",15.77,1.7)
    place("temple_bronze_bell",15.77,1.7)
    place("temple_water_basin",6.90,19.11,yaw=math.pi/2)

    center_y = 22.70
    place("temple_hall_plinth",0,center_y)
    place("temple_stairs",0,center_y-4.21)
    for y in (-2.83,2.85):
        for x in (-4.14,-1.48,1.48,4.14):
            place("temple_hall_post",x,center_y+y,.52)
    for x in (-2.79,2.79):
        place("temple_closed_bay",x,center_y-2.82,.52)
    for x in (-3,0,3):
        place("temple_hall_wall_3m",x,center_y+2.85,.52)
    for x in (-4.14,4.14):
        for dy in (-1.50,1.50):
            place("temple_hall_wall_3m",x,center_y+dy,.52,math.pi/2)
    place("temple_hall_beams",0,center_y,.52)
    place("temple_archive_lower_roof",0,center_y,.52)
    place("temple_archive_upper",0,center_y,.52)
    place("temple_archive_upper_roof",0,center_y,.52)
    for x in (-2.53,-.75,1.03,2.81):
        place("temple_scroll_shelf",x,center_y+2.13,.54)
    for x in (-3.25,3.25):
        place("temple_scroll_shelf",x,center_y+.20,.54,math.copysign(math.pi/2,x))

    paving = [(0,y) for y in (-29,-24,-21,-18,-15,15.25,18.25)]
    paving += [(x,y) for x in (-16.6,-12.0,12.0,16.6) for y in (-4.35,7.65)]
    paving += [(side*x,y) for side in (-1,1) for x,y in ((16.5,-1.5),(16.7,4.65),(16.9,10.65),
                                                        (16.8,13.65),(16.8,16.65),(13.8,17.6),(10.8,17.6),
                                                        (7.8,17.15),(5.1,16.94),(7.0,13.66),(6.4,10.92),
                                                        (3.34,-15.4),(3.5,-21.0),(6.36,-22.26),(9.3,-21.58))]
    for i,(x,y) in enumerate(paving):
        place(f"temple_paving_{i%3+1}",x,y,yaw=(i%3-1)*.10)
    weeds = [(side*x,y) for side in (-1,1) for x,y in ((21.44,-24.0),(21.0,-19.1),(20.92,-13.8),
                                                          (10.4,-19.75),(6.2,-25.6),(13.6,-24.45),
                                                          (18.56,-10.7),(21.03,-1.95),(12.3,-1.6),
                                                          (16.1,10.6),(18.7,11.15),(20.5,16.0),(20.9,24.9),
                                                          (14.8,25.4),(9.2,24.9),(5.77,21.65))]
    for i,(x,y) in enumerate(weeds):
        place("temple_weeds",x,y,yaw=i*.82)
    for x,y in ((-19.47,-20.29),(-18.1,8.04),(-20.42,14.76),(-10.34,21.7),
                (19.41,-20.61),(18.61,5.34),(20.25,13.91),(11.05,24.90)):
        place("temple_rubble",x,y,yaw=x*.91)

    return {
        "GateApproach": [0,-28.9,.04], "OuterCourt": [0,-20,.04],
        "WestStelae": [-15.2,-4.35,.04], "EastBellCourt": [15.5,-3.6,.04],
        "WestRearPassage": [-6,13.2,.04], "EastRearPassage": [6,13.2,.04],
        "ArchiveDoor": [0,20.1,.55], "ArchiveInterior": [0,22.8,.55],
    }
