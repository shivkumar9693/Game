import * as THREE from "three";
import citiesJson from "../data/cities.json";
import npcsJson from "../data/npcs.json";
import { AudioManager } from "../systems/AudioManager";
import type { InputManager } from "../systems/InputManager";
import { SpeechManager } from "../systems/SpeechManager";
import {
  addBox3D,
  addTree3D,
  animateHumanConversationPose,
  buildHumanRig3D,
  createNameSprite,
  resetHumanPose,
  setSittingPose,
  type HumanRig3D,
} from "../three/WorldBuilder3D";
import type { NpcProfile } from "../ui/DialogueBox";

interface TrainNpc {
  profile: NpcProfile;
  rig: HumanRig3D;
  pos: THREE.Vector3;
}

export class TrainScene {
  public readonly scene = new THREE.Scene();
  public readonly camera = new THREE.PerspectiveCamera(68, 16 / 9, 0.1, 160);
  private playerRig: HumanRig3D;
  private playerPos = new THREE.Vector3(0, 0, 3.6);
  private playerYaw = 0;
  private camYaw = 0;
  private walkPhase = 0;
  private swayT = 0;
  private coachGroup = new THREE.Group();
  private fans: THREE.Group[] = [];
  private parallaxStrips: THREE.Group[] = [];
  private npcs: TrainNpc[] = [];
  private firstConvoDone = false;
  private arrivingStarted = false;
  private doorPos = new THREE.Vector3(0, 0, 5.2);
  private activeNpcId: string | null = null;
  private talkTime = 0;
  private camLookTarget = new THREE.Vector3(0, 1.35, 3.6);
  private destinationName = "Jaipur";

  constructor(cityId = "jaipur") {
    const cityCfg = (citiesJson as Array<{ id: string; name: string }>).find((c) => c.id === cityId);
    if (cityCfg) this.destinationName = cityCfg.name;
    this.scene.background = new THREE.Color(0x87ceeb);
    this.scene.fog = new THREE.Fog(0xe2e8f0, 28, 110);

    const hemi = new THREE.HemisphereLight(0xfffbeb, 0x475569, 1.05);
    this.scene.add(hemi);
    const sun = new THREE.DirectionalLight(0xfff7ed, 1.2);
    sun.position.set(10, 18, 8);
    sun.castShadow = true;
    this.scene.add(sun);

    this.scene.add(this.coachGroup);
    this.buildCoach();
    this.buildParallaxScenery();
    this.spawnPassengers();

    this.playerRig = buildHumanRig3D({ shirtColor: "#0f766e", pantsColor: "#1e293b" });
    this.playerRig.root.position.copy(this.playerPos);
    this.scene.add(this.playerRig.root);

    this.camera.position.set(0, 1.9, 6.2);
    this.camera.lookAt(0, 1.35, 3.6);
    AudioManager.startTrainAmbience();
  }

  private buildCoach(): void {
    // Extended coach (z = -9 to +9) so camera at z <= 7.6 never clips behind rear wall!
    addBox3D(this.scene, [0, -0.15, 0], [4.6, 0.3, 18.0], 0x334155);
    addBox3D(this.scene, [0, 0.01, 0], [1.25, 0.02, 17.4], 0x78350f, false);
    addBox3D(this.coachGroup, [0, 3.15, 0], [4.6, 0.2, 18.0], 0xe2e8f0, false);
    addBox3D(this.scene, [0, 1.55, -9.0], [4.6, 3.1, 0.25], 0x1e3a8a);
    addBox3D(this.scene, [0, 1.55, 9.0], [4.6, 3.1, 0.25], 0x1e3a8a);

    // Side walls with wide scenic windows
    for (const sx of [-2.22, 2.22]) {
      addBox3D(this.scene, [sx, 0.45, 0], [0.16, 0.9, 18.0], 0x1e40af);
      addBox3D(this.coachGroup, [sx, 2.72, 0], [0.16, 0.72, 18.0], 0x1e40af, false);
      for (const pz of [-8.0, -4.0, 0.0, 4.0, 8.0]) {
        addBox3D(this.coachGroup, [sx, 1.65, pz], [0.18, 1.65, 0.36], 0x1e40af, false);
      }
    }

    // Blue Sleeper Benches
    for (const bz of [-5.2, -1.8, 1.8, 5.2]) {
      for (const sideX of [-1.45, 1.45]) {
        addBox3D(this.scene, [sideX, 0.45, bz], [1.2, 0.16, 1.4], 0x1d4ed8);
        addBox3D(this.coachGroup, [sideX, 0.82, bz + 0.62], [1.14, 0.6, 0.12], 0x1d4ed8, false);
      }
    }

    // Ceiling Fans
    for (const fz of [-4.5, 0.0, 4.5]) {
      const fan = new THREE.Group();
      fan.position.set(0, 2.94, fz);
      addBox3D(fan, [0, 0, 0], [0.9, 0.04, 0.12], 0xcbd5e1, false);
      addBox3D(fan, [0, 0, 0], [0.12, 0.04, 0.9], 0xcbd5e1, false);
      this.coachGroup.add(fan);
      this.fans.push(fan);
    }

    const exitLabel = createNameSprite(`${this.destinationName.toUpperCase()} DOOR [E]`, "#0f766e");
    exitLabel.position.set(this.doorPos.x, 1.85, this.doorPos.z + 0.5);
    this.scene.add(exitLabel);
  }

  private buildParallaxScenery(): void {
    for (let i = 0; i < 2; i++) {
      const strip = new THREE.Group();
      strip.position.set(0, -1.0, -50 + i * 50);
      this.scene.add(strip);
      this.parallaxStrips.push(strip);

      addBox3D(strip, [-22, -0.3, 0], [34, 0.3, 50], 0x4d7c0f, false);
      addBox3D(strip, [22, -0.3, 0], [34, 0.3, 50], 0x65a30d, false);
      for (let z = -20; z <= 20; z += 10) {
        addTree3D(strip, -9.5, z, 1.2);
        addTree3D(strip, 9.5, z + 3, 1.15);
        addBox3D(strip, [-4.4, 2.2, z], [0.16, 5.0, 0.16], 0x64748b, false);
      }
    }
  }

  private spawnPassengers(): void {
    const trainList = (npcsJson as Array<NpcProfile & {
      pantsColor: string;
      hasGlasses: boolean;
      greyHair: boolean;
      position: { x: number; y: number; z: number };
      rotationY: number;
      isTrainPassenger?: boolean;
    }>).filter((n) => n.isTrainPassenger);

    for (const n of trainList) {
      const rig = buildHumanRig3D({
        shirtColor: n.shirtColor,
        pantsColor: n.pantsColor,
        hasGlasses: n.hasGlasses,
        greyHair: n.greyHair,
      });
      rig.root.position.set(n.position.x, -0.22, n.position.z);
      rig.root.rotation.y = n.rotationY;
      setSittingPose(rig);
      const tag = createNameSprite(`${n.name} [E]`);
      tag.position.set(0, 2.2, 0);
      rig.root.add(tag);
      this.scene.add(rig.root);
      this.npcs.push({
        profile: n,
        rig,
        pos: new THREE.Vector3(n.position.x, 0, n.position.z),
      });
    }
  }

  public markFirstConversationComplete(): void {
    this.firstConvoDone = true;
  }

  public startConversation(npcId: string): void {
    this.activeNpcId = npcId;
  }

  public endConversation(): void {
    if (this.activeNpcId) {
      const npc = this.npcs.find((n) => n.profile.id === this.activeNpcId);
      if (npc) resetHumanPose(npc.rig, true);
    }
    resetHumanPose(this.playerRig, false);
    this.activeNpcId = null;
  }

  private lerpAngle(current: number, target: number, alpha: number): number {
    let diff = target - current;
    while (diff > Math.PI) diff -= Math.PI * 2;
    while (diff < -Math.PI) diff += Math.PI * 2;
    return current + diff * alpha;
  }

  public update(
    dt: number,
    input: InputManager,
    callbacks: {
      onPrompt: (txt: string) => void;
      onOpenDialogue: (npc: NpcProfile) => void;
      onArriveCity: () => void;
    }
  ): void {
    this.swayT += dt * 5.5;
    this.talkTime += dt * 2.5;
    this.coachGroup.position.y = Math.sin(this.swayT) * 0.014;

    for (const f of this.fans) f.rotation.y += 10 * dt;
    for (const strip of this.parallaxStrips) {
      strip.position.z += 24 * dt;
      if (strip.position.z > 50) strip.position.z -= 100;
    }

    const activeNpc = this.activeNpcId
      ? this.npcs.find((n) => n.profile.id === this.activeNpcId) ?? null
      : null;

    if (activeNpc) {
      const toNpcX = activeNpc.pos.x - this.playerPos.x;
      const toNpcZ = activeNpc.pos.z - this.playerPos.z;
      const targetPlayerYaw = Math.atan2(-toNpcX, -toNpcZ);
      this.playerYaw = this.lerpAngle(this.playerYaw, targetPlayerYaw, Math.min(1, dt * 10));

      this.playerRig.leftLeg.rotation.x *= 0.8;
      this.playerRig.rightLeg.rotation.x *= 0.8;
      this.playerRig.root.position.copy(this.playerPos);
      this.playerRig.root.rotation.y = this.playerYaw;

      // Animate seated NPC talking (lip sync, head nods & hand gestures) + player listening
      animateHumanConversationPose(activeNpc.rig, this.talkTime, SpeechManager.isSpeaking(), true);
      animateHumanConversationPose(this.playerRig, this.talkTime + 1.2, false, false);

      // Keep camera strictly inside coach walls while framing both characters!
      const dir = new THREE.Vector3(toNpcX, 0, toNpcZ);
      if (dir.lengthSq() < 0.001) dir.set(1, 0, 0);
      dir.normalize();
      const right = new THREE.Vector3(-dir.z, 0, dir.x);
      const camTarget = new THREE.Vector3()
        .copy(this.playerPos)
        .addScaledVector(dir, -1.1)
        .addScaledVector(right, 0.85);
      camTarget.x = THREE.MathUtils.clamp(camTarget.x, -1.65, 1.65);
      camTarget.y = 1.48;
      camTarget.z = THREE.MathUtils.clamp(camTarget.z, -7.8, 7.7);

      const focusPoint = new THREE.Vector3()
        .copy(this.playerPos)
        .multiplyScalar(0.28)
        .addScaledVector(activeNpc.pos, 0.72);
      focusPoint.y = 1.12;

      this.camera.position.lerp(camTarget, Math.min(1, dt * 6.5));
      this.camLookTarget.lerp(focusPoint, Math.min(1, dt * 7.5));
      this.camera.lookAt(this.camLookTarget);
      callbacks.onPrompt("");
      input.setTouchInteractLabel("TALK", false);
      input.consumeInteract();
      return;
    }

    const lookDx = input.consumeLookDeltaX();
    if (lookDx !== 0) {
      this.camYaw = THREE.MathUtils.clamp(this.camYaw - lookDx * 0.005, -0.85, 0.85);
    }

    const mv = input.getMoveVector();
    const speed = 4.2;
    if (Math.hypot(mv.x, mv.y) > 0.05) {
      const fwdX = -Math.sin(this.camYaw);
      const fwdZ = -Math.cos(this.camYaw);
      const rightX = Math.cos(this.camYaw);
      const rightZ = -Math.sin(this.camYaw);
      const moveX = rightX * mv.x - fwdX * mv.y;
      const moveZ = rightZ * mv.x - fwdZ * mv.y;
      this.playerPos.x = THREE.MathUtils.clamp(this.playerPos.x + moveX * speed * dt, -0.58, 0.58);
      this.playerPos.z = THREE.MathUtils.clamp(this.playerPos.z + moveZ * speed * dt, -5.6, 5.2);

      const targetYaw = Math.atan2(-moveX, -moveZ);
      this.playerYaw = this.lerpAngle(this.playerYaw, targetYaw, Math.min(1, dt * 12));

      this.walkPhase += dt * 10;
      const sw = Math.sin(this.walkPhase) * 0.45;
      this.playerRig.leftLeg.rotation.x = sw;
      this.playerRig.rightLeg.rotation.x = -sw;
      this.playerRig.leftArm.rotation.x = -sw * 0.6;
      this.playerRig.rightArm.rotation.x = sw * 0.6;
    } else {
      this.playerRig.leftLeg.rotation.x *= 0.85;
      this.playerRig.rightLeg.rotation.x *= 0.85;
    }

    this.playerRig.root.position.copy(this.playerPos);
    this.playerRig.root.rotation.y = this.playerYaw;

    // Keep camera strictly inside coach walls!
    const camDist = 2.55;
    const camTarget = new THREE.Vector3(
      THREE.MathUtils.clamp(this.playerPos.x + Math.sin(this.camYaw) * camDist, -1.75, 1.75),
      1.92,
      THREE.MathUtils.clamp(this.playerPos.z + Math.cos(this.camYaw) * camDist, -7.8, 7.7)
    );
    this.camera.position.lerp(camTarget, Math.min(1, dt * 8));
    this.camLookTarget.lerp(new THREE.Vector3(this.playerPos.x, 1.32, this.playerPos.z), Math.min(1, dt * 9));
    this.camera.lookAt(this.camLookTarget);

    let nearestNpc: TrainNpc | null = null;
    let bestDist = 2.6;
    for (const n of this.npcs) {
      const d = this.playerPos.distanceTo(n.pos);
      if (d < bestDist) {
        bestDist = d;
        nearestNpc = n;
      }
    }

    const nearDoor = this.playerPos.distanceTo(this.doorPos) < 2.0;
    if (nearestNpc) {
      callbacks.onPrompt(`Talk to ${nearestNpc.profile.name} [E]`);
      input.setTouchInteractLabel("TALK", true);
      if (input.consumeInteract()) {
        callbacks.onOpenDialogue(nearestNpc.profile);
      }
    } else if (nearDoor) {
      const label = this.firstConvoDone
        ? `Arriving in ${this.destinationName}! Step Off Train [E]`
        : `Step Off in ${this.destinationName} [E]`;
      callbacks.onPrompt(label);
      input.setTouchInteractLabel(this.destinationName.toUpperCase(), true);
      if (input.consumeInteract() && !this.arrivingStarted) {
        this.arrivingStarted = true;
        AudioManager.stopAmbience();
        callbacks.onArriveCity();
      }
    } else {
      callbacks.onPrompt("");
      input.setTouchInteractLabel("TALK", false);
      input.consumeInteract();
    }
  }

  public dispose(): void {
    AudioManager.stopAmbience();
  }
}
