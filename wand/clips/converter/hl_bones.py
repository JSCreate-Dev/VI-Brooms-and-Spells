"""Hogwarts Legacy Biped_Skeleton bone names -> the UE-mannequin names retarget.py already maps onto GTA's SKEL_* bones.
HL has 4 spine bones (Spine..Spine3) where the mannequin has 5; spine_04 is left out, so GTA's Spine4 keeps its rest pose."""
HL2UE = {'Hips': 'pelvis', 'Spine': 'spine_01', 'Spine1': 'spine_02', 'Spine2': 'spine_03', 'Spine3': 'spine_05',
         'Neck': 'neck_01', 'Neck1': 'neck_02', 'Head': 'head'}
for S, s in (('Left', 'l'), ('Right', 'r')):
    HL2UE.update({f'{S}Shoulder': f'clavicle_{s}', f'{S}Arm': f'upperarm_{s}', f'{S}ForeArm': f'lowerarm_{s}', f'{S}Hand': f'hand_{s}',
                  f'{S}UpLeg': f'thigh_{s}', f'{S}Leg': f'calf_{s}', f'{S}Foot': f'foot_{s}', f'{S}ToeBase': f'ball_{s}'})
    for j in (1, 2, 3): HL2UE[f'{S}HandThumb{j}'] = f'thumb_0{j}_{s}'
    for H, u in (('Index', 'index'), ('Middle', 'middle'), ('Ring', 'ring'), ('Pinky', 'pinky')):
        HL2UE[f'{S}InHand{H}'] = f'{u}_metacarpal_{s}'
        for j in (1, 2, 3): HL2UE[f'{S}Hand{H}{j}'] = f'{u}_0{j}_{s}'
def rename(A):
    A['names'] = [HL2UE.get(n, n) for n in A['names']]; return A
