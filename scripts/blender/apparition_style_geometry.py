"""Low-poly Jiangnan spirit costumes and props, in Blender metres (+Z up)."""
import math

from mathutils import Vector


STYLE_COLORS = {
    "SootPaper": (.046,.036,.029,1), "PaperBone": (.70,.61,.43,1),
    "PaperBack": (.39,.33,.24,1), "PaperAsh": (.23,.22,.18,1),
    "Cinnabar": (.60,.063,.032,1), "OldInk": (.025,.023,.021,1),
    "Binding": (.29,.16,.074,1), "RustPetal": (.29,.104,.082,1),
    "PetalRim": (.41,.20,.14,1), "CharRib": (.095,.073,.057,1),
    "JadeFire": (.16,.75,.47,1), "JadeEdge": (.064,.36,.27,1),
    "PaleFire": (.67,.88,.51,1), "RiverWake": (.14,.39,.32,1),
    "WoodMask": (.63,.52,.35,1), "CutMask": (.36,.25,.16,1),
    "WornBrass": (.47,.32,.15,1), "BlackCloth": (.064,.072,.073,1),
    "ClothFold": (.147,.127,.105,1), "FrayedRed": (.31,.068,.040,1),
    "LedgerBlue": (.095,.18,.22,1), "BookPages": (.37,.29,.18,1),
    "LedgerCord": (.44,.15,.076,1), "AmberPaper": (.69,.29,.086,1),
    "AmberFlame": (.92,.53,.18,1),
}


def ribbon(mesh, stitches, widths, color, lateral=(1,0,0)):
    across = Vector(lateral)
    for index in range(len(stitches)-1):
        p,q = Vector(stitches[index]), Vector(stitches[index+1])
        left,right = widths[index],widths[index+1]
        verts = [p-across*left,p+across*left,q+across*right,q-across*right]
        mesh.add(verts,[(0,1,2),(0,2,3)],color)


def rod(mesh, start, finish, radius, color, sides=6):
    a,b = Vector(start),Vector(finish)
    axis = (b-a).normalized()
    basis = Vector((0,0,1)) if abs(axis.z)<.91 else Vector((0,1,0))
    u = axis.cross(basis).normalized()
    v = axis.cross(u)
    points = [p+radius*(math.cos(i*math.tau/sides)*u+math.sin(i*math.tau/sides)*v)
              for p in (a,b) for i in range(sides)]
    faces = [tuple(range(sides-1,-1,-1)),tuple(range(sides,sides*2))]
    faces.extend((i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides))
    mesh.add(points,faces,color)


def block(mesh, center, size, color):
    x,y,z = center
    a,b,h = [v*.5 for v in size]
    mesh.add([(x+dx,y+dy,z+dz) for dz in (-h,h) for dx,dy in ((-a,-b),(a,-b),(a,b),(-a,b))],
             [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color)


def roundel(mesh, x, z, radius, color, y):
    rim = [(x+radius*math.cos(i*math.tau/8),y,z+radius*math.sin(i*math.tau/8)) for i in range(8)]
    mesh.add(rim,[tuple(range(8))],color)


def panel(mesh, polygon, crest, light, dark):
    for i,p in enumerate(polygon):
        mesh.add([p,polygon[(i+1)%len(polygon)],crest],[(0,1,2)],light if i%4 != 1 else dark)


def paper_effigy(MeshParts, root):
    layers = MeshParts()
    panels = [
        ([(-.17,.035,1.20),(.15,.052,1.19),(.21,.072,.93),(.43,.09,.47),(.32,.155,.235),
          (.10,.127,.30),(.06,.136,.13),(-.10,.14,.25),(-.29,.15,.158),(-.37,.174,.44),(-.20,.07,.91)],
         (.023,-.151,.71),"PaperBone","PaperBack"),
        ([(-.135,-.029,1.095),(.111,-.034,1.116),(.183,.028,.885),(.286,.065,.56),(.083,.015,.615),
          (.024,.019,.518),(-.134,.035,.59),(-.293,.05,.49),(-.17,-.008,.85)],(.019,-.161,.85),"PalePaper","PaperBack"),
    ]
    for outline,crest,light,dark in panels:
        panel(layers,outline,crest,light,dark)
    for side in (-1,1):
        polygon = [(side*x,y,z) for x,y,z in ((.131,.02,1.19),(.27,.05,1.12),(.55,.119,.73),
                   (.48,.184,.52),(.38,.173,.69),(.29,.158,.62),(.276,.098,.86),(.153,.02,.96))]
        panel(layers,polygon,(side*.34,-.09,.90),"PaperBone","PaperAsh")
        ribbon(layers,[(side*.27,.009,1.105),(side*.42,.041,.88),(side*.54,.114,.74)],
               [.024,.027,.014],"Cinnabar")
        ribbon(layers,[(side*.29,.14,.565),(side*.335,.17,.41),(side*.38,.215,.317)], [.048,.032,.013],"PaperAsh")
    ribbon(layers,[(-.035,-.162,.86),(.050,-.176,.70),(.109,-.136,.49),(.197,-.084,.31)],[.049,.064,.036,.015],"Cinnabar")
    ribbon(layers,[(-.071,-.158,.86),(-.126,-.108,.71),(-.236,-.016,.62)],[.04,.028,.007],"FrayedRed")
    for side in (-1,1):
        ribbon(layers,[(side*.282,.119,.745),(side*.395,.115,.646),(side*.522,.122,.722)],
               [.020,.029,.015],"FrayedRed")
        ribbon(layers,[(side*.18,.024,.711),(side*.267,.074,.48),(side*.22,.105,.333),
                       (side*.294,.151,.204),(side*.35,.20,.106)],
               [.028,.043,.032,.030,.006],"PaperBack")
    layers.object("PaperBellSkirtAndSplitSleeves",root)

    head=MeshParts()
    face = [(-.124,-.087,1.316),(-.114,-.081,1.504),(-.071,-.083,1.603),(.082,-.082,1.60),
            (.129,-.087,1.493),(.128,-.08,1.321),(.055,-.102,1.232),(-.052,-.102,1.242)]
    panel(head,face,(.012,-.162,1.432),"PaperBone","PaperBack")
    for side in (-1,1):
        x=side*.069
        roundel(head,x,1.395,.030,"Cinnabar",-.170)
        head.add([(x-.025,-.171,1.477),(x+.026,-.171,1.482),(x+.008,-.171,1.449)],[(0,1,2)],"OldInk")
    head.add([(-.035,-.170,1.317),(.034,-.170,1.327),(.018,-.170,1.306),(-.020,-.170,1.299)],[(0,1,2,3)],"Cinnabar")
    crown=[(-.142,-.099,1.526),(-.216,-.105,1.694),(-.122,-.083,1.784),(.062,-.071,1.808),(.185,-.086,1.733),
           (.174,-.101,1.553),(.064,-.115,1.543),(-.053,-.117,1.51)]
    panel(head,crown,(.014,-.151,1.662),"SootPaper","Binding")
    for side in (-1,1):
        wing=[(side*x,y,z) for x,y,z in ((.135,-.043,1.60),(.26,-.009,1.743),(.368,.074,1.778),
                                        (.313,.084,1.670),(.400,.076,1.62),(.283,.04,1.565),(.17,-.042,1.557))]
        panel(head,wing,(side*.237,-.035,1.627),"SootPaper","PaperAsh")
        ribbon(head,[(side*.15,-.108,1.551),(side*.259,-.014,1.557),(side*.359,.048,1.599)],
               [.015,.018,.012],"Cinnabar",(0,0,1))
    for side in (-1,1):
        for offset in (-.025,0,.025):
            roundel(head,side*(.236+offset),1.642+offset*.70,.014,"FrayedRed",-.060)
        ribbon(head,[(side*.15,-.099,1.561),(side*.219,-.082,1.413),(side*.26,-.044,1.278),
                     (side*.33,.004,1.128),(side*.349,.084,1.018)],[.025,.029,.022,.024,.008],"FrayedRed")
    roundel(head,.015,1.665,.052,"Cinnabar",-.167)
    roundel(head,.015,1.665,.021,"PastedRim",-.170)
    head_obj=head.object("FoldedMaskAndWingedPaperCrown",root)
    ash=MeshParts()
    for x,y,z in ((-.25,.12,.22),(.15,.24,.18),(.43,.16,.32),(-.38,.15,.4),(.29,.16,.13),(-.08,.18,.12)):
        ash.add([(x-.029,y,z),(x+.024,y+.042,z+.025),(x+.006,y+.074,z+.091)],[(0,1,2)],"PaperAsh")
    ash.object("TornPaperFlakes",root)
    return head_obj


def rising_flame(mesh, profile, name, sides, phase):
    rings = []
    for level,(x,y,z,radius) in enumerate(profile):
        ring = []
        for i in range(sides):
            theta=i*math.tau/sides+phase+.07*level
            edge=radius*(.91+.13*math.sin(i*1.92+level*.6))
            ring.append((x+edge*math.cos(theta),y+edge*.79*math.sin(theta),
                         z+.026*math.sin(i*1.4+level*.8)*(radius/.25)))
        rings.append(ring)
    mesh.add(rings[0],[tuple(range(sides))[::-1]],name)
    for a,b in zip(rings,rings[1:]):
        for i in range(sides):
            j=(i+1)%sides
            mesh.add([a[i],a[j],b[j],b[i]],[(0,1,2),(0,2,3)],name)
    mesh.add(rings[-1],[tuple(range(sides))],name)


def lantern_spirit(MeshParts, root):
    petals = MeshParts()
    tendrils = MeshParts()
    for i in range(8):
        t=i*math.tau/8
        direction=Vector((math.cos(t),math.sin(t),0))
        across=Vector((-direction.y,direction.x,0))
        def blade(r,s,z):
            return direction*r+across*s+Vector((0,0,z))
        point_h = .48 + .048*math.sin(i*1.7)
        silhouette=[blade(.145,-.044,.091),blade(.29,-.161,.155),blade(.46,-.134,.31),
                    blade(.68,-.021,point_h),blade(.565,.082,point_h-.080),
                    blade(.405,.131,.26),blade(.24,.139,.123),blade(.14,.051,.085)]
        panel(petals,silhouette,blade(.425,0,.22),"RustPetal","CharRib")
        ribbon(petals,[blade(.144,0,.096),blade(.425,0,.225),blade(.588,.002,point_h-.05)],
               [.017,.020,.011],"PetalRim",across)
        if i not in (2,5):
            vertices = [blade(.16,0,.15),blade(.323,.04,.42),blade(.271,.05,.70),blade(.124,.054,.94)]
            for a,b in zip(vertices,vertices[1:]):
                rod(petals,a,b,.012,"CharRib",5)
        if i in (0,3,5):
            ribbon(tendrils,[blade(.38,.05,.20),blade(.49,.192,.17),blade(.67,.265,.10),blade(.83,.225,.105)],
                   [.020,.031,.023,.008],"FrayedRed",across)
    petals.revolve([(.095,.056),(.205,.086),(.23,.147),(.165,.214)],8,"CharRib")
    petals.object("BrokenRedLotusPetals",root).location.z = .46
    tendrils.object("WetCinnabarTies",root).location.z = .46

    flame=MeshParts()
    rising_flame(flame,[(0,0,.21,.148),(-.07,0,.345,.235),(-.097,.025,.492,.242),
                        (.00,.063,.64,.148),(.112,.071,.78,.112),(.057,.089,.941,.071),
                        (-.062,.112,1.100,.035),(-.17,.134,1.259,.009)],"JadeEdge",8,.04)
    rising_flame(flame,[(-.015,-.015,.263,.119),(-.052,-.038,.390,.173),(-.037,-.044,.527,.159),
                        (.074,-.019,.672,.101),(.141,.004,.826,.061),(.079,.015,.991,.022),
                        (.019,.034,1.124,.006)],"JadeFire",7,.19)
    rising_flame(flame,[(-.034,-.099,.279,.079),(-.066,-.097,.394,.103),(-.024,-.066,.521,.083),
                        (.083,-.046,.658,.043),(.091,-.034,.762,.011)],"PaleFire",6,.29)
    for side in (-1,1):
        ribbon(flame,[(side*.115,-.129,.34),(side*.287,-.113,.48),(side*.231,-.097,.625),
                       (side*.326,-.079,.75),(side*.287,-.060,.860)],
               [.034,.077,.038,.026,.006],"JadeFire")
    flame_obj=flame.object("ThreeTonguedJadeFlame",root)
    flame_obj.location.z = .46
    wave=MeshParts()
    for radius in (.61,.88,1.13):
        for i in range(24):
            if (i+int(radius*20))%7 < 3:
                continue
            a,b=i*math.tau/24,(i+1)*math.tau/24
            z=.028+(1.13-radius)*.014
            wave.add([(r*math.cos(t),r*.59*math.sin(t),z) for r,t in
                       ((radius,a),(radius+.020,a),(radius+.020,b),(radius,b))],[(0,1,2,3)],"RiverWake")
    wave.object("ThreeBrokenWaterRings",root)
    return flame_obj


def attach(mesh, name, armature, bone):
    obj = mesh.object(name,armature)
    mod = obj.modifiers.new("Fitted original rig","ARMATURE")
    mod.object = armature
    obj.vertex_groups.new(name=bone).add(list(range(len(obj.data.vertices))),1.0,"REPLACE")
    return obj


def keeper_details(MeshParts, armature):
    mask=MeshParts()
    polygon=[(-.118,-.161,1.516),(-.128,-.153,1.635),(-.089,-.166,1.693),(-.015,-.185,1.738),
             (.074,-.163,1.702),(.124,-.153,1.642),(.111,-.16,1.524),(.071,-.172,1.465),
             (.025,-.183,1.416),(-.031,-.185,1.422),(-.081,-.174,1.469)]
    panel(mask,polygon,(.005,-.244,1.567),"WoodMask","CutMask")
    for side in (-1,1):
        x=.062*side
        mask.add([(x-.030,-.249,1.627),(x+.032,-.249,1.620),(x+.023,-.249,1.595),(x-.021,-.249,1.588)],
                 [(0,1,2,3)],"OldInk")
        mask.add([(x-.028,-.250,1.638),(x+.04,-.250,1.643),(x+.014,-.250,1.626),(x-.019,-.250,1.625)],
                 [(0,1,2,3)],"FrayedRed")
    ribbon(mask,[(.007,-.251,1.690),(.018,-.251,1.665),(.006,-.251,1.643)],[.014,.022,.008],"Cinnabar")
    ribbon(mask,[(.088,-.196,1.51),(.055,-.225,1.499),(.071,-.211,1.474)],[.004,.005,.003],"OldInk")
    ribbon(mask,[(-.047,-.212,1.473),(.002,-.217,1.462),(.044,-.213,1.471)],[.004,.006,.005],"OldInk")
    mask_obj=attach(mask,"LacqueredKeeperMask",armature,"Head")

    hood_tail=MeshParts()
    for side in (-1,1):
        panel(hood_tail,[(side*.065,-.040,1.73),(side*.163,-.014,1.778),(side*.220,.092,1.745),
                         (side*.153,.106,1.648),(side*.084,.070,1.613)],
                        (side*.125,-.08,1.696),"BlackCloth","ClothFold")
    tail=attach(hood_tail,"PointedInkHoodEdges",armature,"Head")

    mantle=MeshParts()
    for side in (-1,1):
        outline=[(side*.070,-.12,1.43),(side*.202,-.055,1.408),(side*.304,-.025,1.27),
                 (side*.275,.04,1.200),(side*.173,.123,1.202),(side*.13,.150,1.321),(side*.081,.112,1.418)]
        panel(mantle,outline,(side*.169,-.122,1.326),"BlackCloth","ClothFold")
        ribbon(mantle,[(side*.084,-.166,1.393),(side*.142,-.169,1.210),(side*.126,-.176,.963),
                       (side*.181,-.205,.766),(side*.177,-.163,.408 if side==1 else .539)],
               [.043,.079,.077,.069,.012],"BlackCloth")
        ribbon(mantle,[(side*.111,-.178,1.387),(side*.187,-.186,1.211),(side*.171,-.184,.957),
                       (side*.227,-.212,.754),(side*.184,-.171,.416 if side==1 else .545)],
               [.017,.033,.030,.028,.006],"FrayedRed")
    mantle_obj=attach(mantle,"AsymmetricInkStoles",armature,"UpperChest")
    hem=MeshParts()
    for side in (-1,1):
        ribbon(hem,[(side*.16,.088,.86),(side*.239,.123,.57),(side*.282,.174,.29),
                    (side*.319,.209,.080)], [.105,.091,.067,.008],"BlackCloth")
        ribbon(hem,[(side*.12,.152,.70),(side*.153,.173,.43),(side*.167,.208,.203),
                    (side*.106,.235,.075)], [.074,.064,.055,.009],"ClothFold")
    hem_obj=attach(hem,"SplitCharcoalTrain",armature,"Hips")

    beads=MeshParts()
    for i in range(11):
        x=(i-5)*.021
        z=1.119+abs(i-5)**1.62*.015
        rod(beads,(x,-.183,z-.011),(x,-.188,z+.011),.012,"WornBrass",6)
    block(beads,(0,-.196,1.081),(.035,.014,.070),"WornBrass")
    beads_obj=attach(beads,"TarnishedPrayerBeads",armature,"UpperChest")
    return mask_obj,tail,mantle_obj,beads_obj,hem_obj


def innkeeper_details(MeshParts, armature):
    ledgers=MeshParts()
    for i in range(3):
        w=.120+i*.013
        x=.188+.012*i
        y=-.190-.028*i
        z=.92+.015*i
        block(ledgers,(x,y,z),(w,.044,.202),"LedgerBlue")
        block(ledgers,(x-.009,y-.023,z),(.080,.010,.174),"BookPages")
        block(ledgers,(x-.025,y-.031,z+.063),(.067,.008,.019),"PastedRim")
    ribbon(ledgers,[(.134,-.267,1.029),(.169,-.270,.960),(.205,-.269,.865),(.231,-.258,.821)],
           [.009,.009,.010,.009],"LedgerCord")
    books=attach(ledgers,"ThreadBoundLedgerBundle",armature,"Hips")

    apron=MeshParts()
    panel(apron,[(-.177,-.158,.981),(.142,-.177,.991),(.212,-.191,.70),(.227,-.146,.433),
                 (.142,-.144,.451),(.088,-.156,.334),(-.011,-.157,.409),(-.077,-.153,.324),
                 (-.174,-.165,.431),(-.230,-.16,.496),(-.213,-.194,.715)],
                (-.026,-.229,.674),"BlackCloth","ClothFold")
    ribbon(apron,[(-.144,-.166,.974),(-.193,-.203,.718),(-.211,-.177,.497),(-.152,-.170,.437)],
           [.015,.021,.014,.005],"FrayedRed")
    ribbon(apron,[(.137,-.185,.974),(.203,-.200,.704),(.213,-.157,.470)],
           [.012,.014,.008],"FrayedRed")
    apron_obj=attach(apron,"TornInnkeepersApron",armature,"Hips")

    lantern=MeshParts()
    cx,cy=-.447,-.048
    for x in (-.086,.086):
        for y in (-.076,.076):
            rod(lantern,(cx+x,cy+y,.587),(cx+x,cy+y,.788 if x!=.086 or y<0 else .714),.012,"Binding",4)
    block(lantern,(cx,cy,.582),(.206,.185,.026),"Binding")
    block(lantern,(cx-.025,cy,.799),(.155,.187,.041),"Binding")
    for side in (-1,1):
        x=cx+side*.082
        lantern.add([(cx-.075,cy+side*.074,.601),(cx+.073,cy+side*.074,.607),
                     (cx+.054,cy+side*.074,.722),(cx-.061,cy+side*.074,.776)],[(0,1,2,3)],"AmberPaper")
        lantern.add([(x,cy-.069,.611),(x,cy+.067,.609),(x,cy+.055,.731),(x,cy-.062,.771)],[(0,1,2,3)],"AmberPaper")
    rod(lantern,(cx-.05,cy,.806),(cx,cy,.870),.016,"LedgerCord",5)
    rod(lantern,(cx,cy,.870),(cx+.062,cy,.806),.016,"LedgerCord",5)
    rod(lantern,(cx-.013,cy,.622),(cx+.008,cy,.721),.022,"AmberFlame",5)
    lamp=attach(lantern,"BrokenSquareHandLantern",armature,"RightHand")
    return books,apron_obj,lamp
