import * as THREE from "three";

export interface HumanRig3D {
  root: THREE.Group;
  head: THREE.Group;
  lips: THREE.Mesh;
  leftLeg: THREE.Group;
  rightLeg: THREE.Group;
  leftLowerLeg: THREE.Group;
  rightLowerLeg: THREE.Group;
  leftArm: THREE.Group;
  rightArm: THREE.Group;
  leftForearm: THREE.Group;
  rightForearm: THREE.Group;
}

export function createNameSprite(text: string, bgColor = "#0f172a"): THREE.Sprite {
  const canvas = document.createElement("canvas");
  canvas.width = 256;
  canvas.height = 64;
  const ctx = canvas.getContext("2d");
  if (ctx) {
    ctx.fillStyle = bgColor;
    ctx.beginPath();
    ctx.roundRect(12, 10, 232, 44, 14);
    ctx.fill();
    ctx.strokeStyle = "#fbbf24";
    ctx.lineWidth = 3;
    ctx.stroke();
    ctx.fillStyle = "#fef3c7";
    ctx.font = "bold 21px system-ui, sans-serif";
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.fillText(text, 128, 33);
  }
  const tex = new THREE.CanvasTexture(canvas);
  const mat = new THREE.SpriteMaterial({ map: tex, transparent: true });
  const sprite = new THREE.Sprite(mat);
  sprite.scale.set(1.75, 0.44, 1);
  return sprite;
}

export function buildHumanRig3D(opts: {
  shirtColor: string;
  pantsColor?: string;
  hasGlasses?: boolean;
  greyHair?: boolean;
}): HumanRig3D {
  const root = new THREE.Group();

  const skinColor = new THREE.Color(0xc58c68);
  const skinShade = skinColor.clone().multiplyScalar(0.88);
  const shirtCol = new THREE.Color(opts.shirtColor);
  const shirtColDark = shirtCol.clone().multiplyScalar(0.80);
  const pantsCol = new THREE.Color(opts.pantsColor ?? "#1e293b");
  const pantsColDark = pantsCol.clone().multiplyScalar(0.86);

  const skinMat = new THREE.MeshStandardMaterial({ color: skinColor, roughness: 0.62, metalness: 0.02 });
  const skinShadeMat = new THREE.MeshStandardMaterial({ color: skinShade, roughness: 0.65 });
  const shirtMat = new THREE.MeshStandardMaterial({ color: shirtCol, roughness: 0.86 });
  const collarMat = new THREE.MeshStandardMaterial({ color: shirtColDark, roughness: 0.84 });
  const pantsMat = new THREE.MeshStandardMaterial({ color: pantsCol, roughness: 0.88 });
  const calfMat = new THREE.MeshStandardMaterial({ color: pantsColDark, roughness: 0.90 });
  const hairMat = new THREE.MeshStandardMaterial({
    color: opts.greyHair ? 0xb8bec8 : 0x171412,
    roughness: 0.82,
  });
  const leatherMat = new THREE.MeshStandardMaterial({ color: 0x231a15, roughness: 0.45, metalness: 0.1 });
  const soleMat = new THREE.MeshStandardMaterial({ color: 0xe5e7eb, roughness: 0.78 });
  const metalMat = new THREE.MeshStandardMaterial({ color: 0xd1d5db, roughness: 0.25, metalness: 0.8 });

  // Soft ground contact shadow
  const shadow = new THREE.Mesh(
    new THREE.CircleGeometry(0.36, 24),
    new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.24 })
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = 0.015;
  root.add(shadow);

  // Pelvis + Leather Belt + Buckle
  const pelvis = new THREE.Mesh(new THREE.SphereGeometry(0.162, 16, 12), pantsMat);
  pelvis.position.set(0, 0.86, 0);
  pelvis.scale.set(1.10, 0.64, 0.70);
  root.add(pelvis);

  const belt = new THREE.Mesh(new THREE.CylinderGeometry(0.174, 0.178, 0.048, 18), leatherMat);
  belt.position.set(0, 0.93, 0);
  belt.scale.set(1.06, 1, 0.68);
  root.add(belt);

  const buckle = new THREE.Mesh(new THREE.BoxGeometry(0.048, 0.04, 0.018), metalMat);
  buckle.position.set(0, 0.93, -0.122);
  root.add(buckle);

  // Articulated Legs (Thigh + Knee Pivot + Calf + Sculpted Shoe with Sole)
  const makeLeg = (x: number): { leg: THREE.Group; lower: THREE.Group } => {
    const leg = new THREE.Group();
    leg.position.set(x, 0.84, 0);

    const thigh = new THREE.Mesh(new THREE.CapsuleGeometry(0.076, 0.24, 6, 12), pantsMat);
    thigh.position.set(0, -0.18, 0);
    thigh.castShadow = true;
    leg.add(thigh);

    const lower = new THREE.Group();
    lower.position.set(0, -0.37, 0);
    leg.add(lower);

    const knee = new THREE.Mesh(new THREE.SphereGeometry(0.066, 12, 10), pantsMat);
    lower.add(knee);

    const calf = new THREE.Mesh(new THREE.CapsuleGeometry(0.060, 0.24, 6, 12), calfMat);
    calf.position.set(0, -0.17, 0.008);
    calf.castShadow = true;
    lower.add(calf);

    const shoeUpper = new THREE.Mesh(new THREE.CapsuleGeometry(0.055, 0.13, 6, 12), leatherMat);
    shoeUpper.rotation.x = Math.PI / 2;
    shoeUpper.position.set(0, -0.37, -0.045);
    shoeUpper.scale.set(1.02, 1.0, 0.72);
    lower.add(shoeUpper);

    const shoeSole = new THREE.Mesh(new THREE.CapsuleGeometry(0.057, 0.135, 6, 12), soleMat);
    shoeSole.rotation.x = Math.PI / 2;
    shoeSole.position.set(0, -0.40, -0.045);
    shoeSole.scale.set(1.05, 1.0, 0.30);
    lower.add(shoeSole);

    root.add(leg);
    return { leg, lower };
  };
  const lLeg = makeLeg(-0.10);
  const rLeg = makeLeg(0.10);
  const leftLeg = lLeg.leg;
  const rightLeg = rLeg.leg;
  const leftLowerLeg = lLeg.lower;
  const rightLowerLeg = rLeg.lower;

  // Seamless Lathe Torso (zero wavy intersection seam across chest!)
  const torsoProfile = [
    new THREE.Vector2(0.001, -0.25),
    new THREE.Vector2(0.165, -0.25),
    new THREE.Vector2(0.170, -0.10),
    new THREE.Vector2(0.198, 0.12),
    new THREE.Vector2(0.205, 0.22),
    new THREE.Vector2(0.135, 0.27),
    new THREE.Vector2(0.085, 0.29),
    new THREE.Vector2(0.001, 0.29),
  ];
  const torso = new THREE.Group();
  torso.position.set(0, 1.18, 0);
  root.add(torso);

  const torsoMesh = new THREE.Mesh(new THREE.LatheGeometry(torsoProfile, 22), shirtMat);
  torsoMesh.scale.set(1.05, 1.0, 0.66);
  torsoMesh.castShadow = true;
  torso.add(torsoMesh);

  for (const sx of [-0.195, 0.195]) {
    const shoulder = new THREE.Mesh(new THREE.SphereGeometry(0.066, 12, 10), shirtMat);
    shoulder.position.set(sx, 0.19, 0);
    torso.add(shoulder);
  }

  const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.072, 0.088, 0.055, 18), collarMat);
  collar.position.set(0, 0.295, 0);
  collar.scale.set(1, 1, 0.90);
  torso.add(collar);

  // Articulated Arms + Natural Bend + Watch + Sculpted Hands
  const makeArm = (x: number, withWatch: boolean): { arm: THREE.Group; forearm: THREE.Group } => {
    const arm = new THREE.Group();
    arm.position.set(x, 1.37, 0);

    const upperArm = new THREE.Mesh(new THREE.CapsuleGeometry(0.054, 0.18, 6, 12), shirtMat);
    upperArm.position.set(0, -0.12, 0);
    upperArm.castShadow = true;
    arm.add(upperArm);

    const elbow = new THREE.Mesh(new THREE.SphereGeometry(0.045, 10, 8), skinMat);
    elbow.position.set(0, -0.24, 0.01);
    arm.add(elbow);

    const forearm = new THREE.Group();
    forearm.position.set(0, -0.24, 0);
    forearm.rotation.x = 0.22;
    arm.add(forearm);

    const lowerMesh = new THREE.Mesh(new THREE.CapsuleGeometry(0.042, 0.18, 6, 12), skinMat);
    lowerMesh.position.set(0, -0.12, 0);
    lowerMesh.castShadow = true;
    forearm.add(lowerMesh);

    if (withWatch) {
      const watch = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.045, 0.025, 14), leatherMat);
      watch.position.set(0, -0.21, 0);
      forearm.add(watch);
    }

    const hand = new THREE.Mesh(new THREE.SphereGeometry(0.042, 12, 10), skinShadeMat);
    hand.position.set(0, -0.26, -0.01);
    hand.scale.set(0.76, 1.15, 0.95);
    forearm.add(hand);

    root.add(arm);
    return { arm, forearm };
  };
  const lArm = makeArm(-0.228, true);
  const rArm = makeArm(0.228, false);
  const leftArm = lArm.arm;
  const rightArm = rArm.arm;
  const leftForearm = lArm.forearm;
  const rightForearm = rArm.forearm;

  // Sculpted Head, Neck, Jaw, Ears, Natural Almond Eyes & Smooth Hairline
  const headGroup = new THREE.Group();
  headGroup.position.set(0, 1.63, 0);
  root.add(headGroup);

  const neck = new THREE.Mesh(new THREE.CylinderGeometry(0.052, 0.060, 0.14, 14), skinShadeMat);
  neck.position.set(0, -0.13, 0);
  headGroup.add(neck);

  const cranium = new THREE.Mesh(new THREE.SphereGeometry(0.130, 24, 18), skinMat);
  cranium.scale.set(0.88, 1.08, 0.96);
  cranium.castShadow = true;
  headGroup.add(cranium);

  const jaw = new THREE.Mesh(new THREE.SphereGeometry(0.092, 16, 12), skinMat);
  jaw.position.set(0, -0.056, -0.024);
  jaw.scale.set(0.86, 0.82, 0.95);
  headGroup.add(jaw);

  for (const ex of [-0.114, 0.114]) {
    const ear = new THREE.Mesh(new THREE.SphereGeometry(0.023, 10, 8), skinShadeMat);
    ear.position.set(ex, -0.005, 0.005);
    ear.scale.set(0.45, 1.15, 0.75);
    headGroup.add(ear);
  }

  const nose = new THREE.Mesh(new THREE.SphereGeometry(0.016, 10, 8), skinShadeMat);
  nose.position.set(0, -0.012, -0.124);
  nose.scale.set(0.72, 1.32, 0.95);
  headGroup.add(nose);

  // Natural Almond Eyes + Upper Eyelids (no startled staring!)
  const scleraMat = new THREE.MeshStandardMaterial({ color: 0xf1f5f9, roughness: 0.35 });
  const irisMat = new THREE.MeshBasicMaterial({ color: 0x291d18 });
  for (const ex of [-0.041, 0.041]) {
    const sclera = new THREE.Mesh(new THREE.SphereGeometry(0.017, 12, 10), scleraMat);
    sclera.position.set(ex, 0.020, -0.112);
    sclera.scale.set(1.22, 0.54, 0.55);
    headGroup.add(sclera);

    const iris = new THREE.Mesh(new THREE.SphereGeometry(0.0105, 10, 8), irisMat);
    iris.position.set(ex, 0.019, -0.119);
    iris.scale.set(1.0, 0.85, 0.65);
    headGroup.add(iris);

    const eyelid = new THREE.Mesh(new THREE.BoxGeometry(0.036, 0.007, 0.014), skinShadeMat);
    eyelid.position.set(ex, 0.029, -0.118);
    headGroup.add(eyelid);

    const brow = new THREE.Mesh(new THREE.BoxGeometry(0.036, 0.0065, 0.010), hairMat);
    brow.position.set(ex, 0.044, -0.119);
    headGroup.add(brow);
  }

  const lipsMat = new THREE.MeshStandardMaterial({ color: 0x8c4a42, roughness: 0.70 });
  const lips = new THREE.Mesh(new THREE.SphereGeometry(0.015, 10, 8), lipsMat);
  lips.position.set(0, -0.068, -0.114);
  lips.scale.set(1.45, 0.44, 0.62);
  headGroup.add(lips);

  if (opts.greyHair) {
    const stache = new THREE.Mesh(new THREE.SphereGeometry(0.014, 10, 8), hairMat);
    stache.position.set(0, -0.044, -0.122);
    stache.scale.set(2.3, 0.48, 0.65);
    headGroup.add(stache);
  }

  // Smooth Hairline (offset slightly outward to prevent z-fighting seam!)
  const topHair = new THREE.Mesh(new THREE.SphereGeometry(0.136, 20, 14), hairMat);
  topHair.position.set(0, 0.072, 0.016);
  topHair.scale.set(0.89, 0.68, 0.94);
  headGroup.add(topHair);

  const backHair = new THREE.Mesh(new THREE.SphereGeometry(0.128, 18, 12), hairMat);
  backHair.position.set(0, 0.014, 0.042);
  backHair.scale.set(0.89, 0.84, 0.78);
  headGroup.add(backHair);

  if (opts.hasGlasses) {
    const lensMat = new THREE.MeshStandardMaterial({
      color: 0xe0f2fe,
      transparent: true,
      opacity: 0.30,
      roughness: 0.15,
    });
    const frameMat = new THREE.MeshStandardMaterial({ color: 0x1e293b, roughness: 0.4, metalness: 0.4 });
    for (const gx of [-0.041, 0.041]) {
      const lens = new THREE.Mesh(new THREE.BoxGeometry(0.048, 0.028, 0.005), lensMat);
      lens.position.set(gx, 0.020, -0.132);
      headGroup.add(lens);

      const rim = new THREE.Mesh(new THREE.BoxGeometry(0.052, 0.005, 0.007), frameMat);
      rim.position.set(gx, 0.034, -0.133);
      headGroup.add(rim);
    }
    const bridge = new THREE.Mesh(new THREE.BoxGeometry(0.024, 0.005, 0.007), frameMat);
    bridge.position.set(0, 0.024, -0.133);
    headGroup.add(bridge);
  }

  return {
    root,
    head: headGroup,
    lips,
    leftLeg,
    rightLeg,
    leftLowerLeg,
    rightLowerLeg,
    leftArm,
    rightArm,
    leftForearm,
    rightForearm,
  };
}

export function setSittingPose(rig: HumanRig3D): void {
  rig.leftLeg.rotation.x = 1.48;
  rig.rightLeg.rotation.x = 1.48;
  rig.leftLowerLeg.rotation.x = -1.48;
  rig.rightLowerLeg.rotation.x = -1.48;
  rig.leftArm.rotation.x = 0.45;
  rig.rightArm.rotation.x = 0.45;
}

export function animateHumanConversationPose(
  rig: HumanRig3D,
  time: number,
  isSpeaking: boolean,
  isSitting = false
): void {
  if (isSpeaking) {
    // Natural mouth movement + expressive head & hand gestures like GTA NPCs
    const mouthWave = Math.abs(Math.sin(time * 13.5)) * 0.75 + Math.abs(Math.sin(time * 7.2)) * 0.35;
    rig.lips.scale.y = 0.44 + mouthWave * 0.85;
    rig.lips.position.y = -0.068 - mouthWave * 0.007;

    rig.head.rotation.x = THREE.MathUtils.lerp(rig.head.rotation.x, Math.sin(time * 3.1) * 0.08, 0.16);
    rig.head.rotation.y = THREE.MathUtils.lerp(rig.head.rotation.y, Math.sin(time * 1.9) * 0.11, 0.14);
    rig.head.rotation.z = THREE.MathUtils.lerp(rig.head.rotation.z, Math.cos(time * 2.3) * 0.045, 0.14);

    const baseArmX = isSitting ? 0.42 : 0.28;
    rig.leftArm.rotation.x = THREE.MathUtils.lerp(rig.leftArm.rotation.x, baseArmX + Math.sin(time * 2.6) * 0.16, 0.14);
    rig.rightArm.rotation.x = THREE.MathUtils.lerp(rig.rightArm.rotation.x, baseArmX + 0.08 + Math.cos(time * 3.0) * 0.20, 0.14);
    rig.leftArm.rotation.z = THREE.MathUtils.lerp(rig.leftArm.rotation.z, -0.08 - Math.sin(time * 2.2) * 0.06, 0.14);
    rig.rightArm.rotation.z = THREE.MathUtils.lerp(rig.rightArm.rotation.z, 0.08 + Math.cos(time * 2.4) * 0.06, 0.14);
    rig.leftForearm.rotation.x = THREE.MathUtils.lerp(rig.leftForearm.rotation.x, 0.65 + Math.sin(time * 4.2) * 0.25, 0.16);
    rig.rightForearm.rotation.x = THREE.MathUtils.lerp(rig.rightForearm.rotation.x, 0.72 + Math.cos(time * 3.8) * 0.28, 0.16);
  } else {
    // Attentive listening posture with subtle micro-nods
    rig.lips.scale.y = THREE.MathUtils.lerp(rig.lips.scale.y, 0.44, 0.25);
    rig.lips.position.y = THREE.MathUtils.lerp(rig.lips.position.y, -0.068, 0.25);

    rig.head.rotation.x = THREE.MathUtils.lerp(rig.head.rotation.x, Math.sin(time * 1.6) * 0.035, 0.1);
    rig.head.rotation.y = THREE.MathUtils.lerp(rig.head.rotation.y, 0, 0.1);
    rig.head.rotation.z = THREE.MathUtils.lerp(rig.head.rotation.z, 0, 0.1);

    const restArmX = isSitting ? 0.42 : 0.06;
    const restForearmX = isSitting ? 0.35 : 0.24;
    rig.leftArm.rotation.x = THREE.MathUtils.lerp(rig.leftArm.rotation.x, restArmX, 0.12);
    rig.rightArm.rotation.x = THREE.MathUtils.lerp(rig.rightArm.rotation.x, restArmX, 0.12);
    rig.leftArm.rotation.z = THREE.MathUtils.lerp(rig.leftArm.rotation.z, 0, 0.12);
    rig.rightArm.rotation.z = THREE.MathUtils.lerp(rig.rightArm.rotation.z, 0, 0.12);
    rig.leftForearm.rotation.x = THREE.MathUtils.lerp(rig.leftForearm.rotation.x, restForearmX, 0.12);
    rig.rightForearm.rotation.x = THREE.MathUtils.lerp(rig.rightForearm.rotation.x, restForearmX, 0.12);
  }
}

export function resetHumanPose(rig: HumanRig3D, isSitting = false): void {
  rig.lips.scale.y = 0.44;
  rig.lips.position.y = -0.068;
  rig.head.rotation.set(0, 0, 0);
  rig.leftArm.rotation.z = 0;
  rig.rightArm.rotation.z = 0;
  rig.leftForearm.rotation.x = 0.22;
  rig.rightForearm.rotation.x = 0.22;
  if (isSitting) {
    rig.leftArm.rotation.x = 0.45;
    rig.rightArm.rotation.x = 0.45;
  } else {
    rig.leftArm.rotation.x = 0;
    rig.rightArm.rotation.x = 0;
  }
}

export function addBox3D(
  parent: THREE.Object3D,
  pos: [number, number, number],
  size: [number, number, number],
  color: string | number,
  castShadow = true
): THREE.Mesh {
  const mesh = new THREE.Mesh(
    new THREE.BoxGeometry(size[0], size[1], size[2]),
    new THREE.MeshStandardMaterial({ color, roughness: 0.85 })
  );
  mesh.position.set(pos[0], pos[1], pos[2]);
  mesh.castShadow = castShadow;
  mesh.receiveShadow = true;
  parent.add(mesh);
  return mesh;
}

export function addIndianBuilding3D(
  parent: THREE.Object3D,
  x: number,
  z: number,
  w: number,
  h: number,
  d: number,
  wallColor: number,
  trimColor = 0x9a3412
): void {
  const g = new THREE.Group();
  g.position.set(x, 0, z);

  // Plinth + Main Body + Parapet + Coping
  addBox3D(g, [0, 0.2, 0], [w + 0.3, 0.4, d + 0.3], 0x78716c);
  addBox3D(g, [0, h / 2, 0], [w, h, d], wallColor);
  addBox3D(g, [0, h + 0.35, 0], [w + 0.2, 0.7, d + 0.2], wallColor);
  addBox3D(g, [0, h + 0.72, 0], [w + 0.28, 0.12, d + 0.28], trimColor);

  // Rooftop Blue Water Tank
  const tank = new THREE.Mesh(
    new THREE.CylinderGeometry(0.55, 0.55, 1.05, 14),
    new THREE.MeshStandardMaterial({ color: 0x0284c7, roughness: 0.5 })
  );
  tank.position.set(w * 0.22, h + 1.2, d * 0.18);
  g.add(tank);

  // Teak Door + Chajja Overhang + Recessed Windows on front (-Z & +Z)
  for (const dir of [-1, 1]) {
    addBox3D(g, [0, 1.15, dir * (d / 2 + 0.04)], [1.2, 2.3, 0.08], 0x451a03, false);
    addBox3D(g, [0, 2.4, dir * (d / 2 + 0.26)], [1.5, 0.14, 0.5], 0x94a3b8, false);
    for (const wx of [-w * 0.28, w * 0.28]) {
      addBox3D(g, [wx, 2.1, dir * (d / 2 + 0.04)], [1.1, 1.0, 0.08], 0x1e293b, false);
      addBox3D(g, [wx, 2.68, dir * (d / 2 + 0.22)], [1.3, 0.12, 0.42], 0x94a3b8, false);
    }
  }

  parent.add(g);
}

export function addTree3D(parent: THREE.Object3D, x: number, z: number, scale = 1): void {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  g.scale.setScalar(scale);

  const trunk = new THREE.Mesh(
    new THREE.CylinderGeometry(0.2, 0.28, 2.8, 8),
    new THREE.MeshStandardMaterial({ color: 0x5c3d28, roughness: 0.95 })
  );
  trunk.position.y = 1.4;
  trunk.castShadow = true;
  g.add(trunk);

  const leafMat = new THREE.MeshStandardMaterial({ color: 0x2f7d32, roughness: 0.88 });
  const c1 = new THREE.Mesh(new THREE.SphereGeometry(1.4, 12, 10), leafMat);
  c1.position.y = 3.3;
  c1.castShadow = true;
  g.add(c1);

  const c2 = new THREE.Mesh(new THREE.SphereGeometry(1.05, 10, 8), leafMat);
  c2.position.set(0.8, 2.9, 0.4);
  g.add(c2);

  parent.add(g);
}

export function addStreetLamp3D(parent: THREE.Object3D, x: number, z: number): void {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  addBox3D(g, [0, 2.3, 0], [0.14, 4.6, 0.14], 0x334155);
  addBox3D(g, [0.4, 4.55, 0], [0.9, 0.1, 0.12], 0x334155, false);
  const bulb = new THREE.Mesh(
    new THREE.SphereGeometry(0.16, 10, 8),
    new THREE.MeshBasicMaterial({ color: 0xfef08a })
  );
  bulb.position.set(0.8, 4.46, 0);
  g.add(bulb);
  parent.add(g);
}

export function addAutoRickshaw3D(parent: THREE.Object3D, x: number, z: number, rotY = 0): THREE.Group {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  g.rotation.y = rotY;
  const wheelMat = new THREE.MeshStandardMaterial({ color: 0x111827, roughness: 0.9 });
  for (const [wx, wz] of [[0, 0.85], [-0.65, -0.7], [0.65, -0.7]] as Array<[number, number]>) {
    const w = new THREE.Mesh(new THREE.CylinderGeometry(0.26, 0.26, 0.16, 14), wheelMat);
    w.rotation.z = Math.PI / 2;
    w.position.set(wx, 0.26, wz);
    g.add(w);
  }
  addBox3D(g, [0, 0.62, 0], [1.3, 0.58, 2.1], 0x16a34a);
  addBox3D(g, [0, 0.50, 0.9], [1.1, 0.40, 0.55], 0xfacc15);
  addBox3D(g, [0, 1.32, -0.1], [1.26, 0.85, 1.65], 0x1e293b);
  addBox3D(g, [0, 1.18, 0.72], [1.05, 0.50, 0.06], 0x93c5fd, false);
  parent.add(g);
  return g;
}
