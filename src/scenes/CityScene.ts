import * as THREE from "three";
import citiesJson from "../data/cities.json";
import landmarksJson from "../data/landmarks.json";
import npcsJson from "../data/npcs.json";
import type { InputManager } from "../systems/InputManager";
import { SpeechManager } from "../systems/SpeechManager";
import {
  addAutoRickshaw3D,
  addBox3D,
  addIndianBuilding3D,
  addStreetLamp3D,
  addTree3D,
  animateHumanConversationPose,
  buildHumanRig3D,
  createNameSprite,
  resetHumanPose,
  type HumanRig3D,
} from "../three/WorldBuilder3D";
import type { NpcProfile } from "../ui/DialogueBox";
import type { LandmarkData } from "../ui/LandmarkPopup";

interface CityNpc {
  profile: NpcProfile;
  rig: HumanRig3D;
  pos: THREE.Vector3;
  baseY: number;
  defaultRotationY: number;
  zoneLabel: string;
}

interface BoxCollider {
  minX: number;
  maxX: number;
  minZ: number;
  maxZ: number;
}

interface CityConfig {
  id: string;
  name: string;
  state: string;
  language: string;
  langCode: string;
  trainName: string;
  stallItem?: string;
  greeting?: { hindi: string; romanized: string; english: string };
  palette: {
    ground: number;
    stationWall: number;
    stationTrim: number;
    houseA: number;
    houseB: number;
    houseC: number;
    marketWall: number;
  };
  landmarks: {
    station: string;
    stall: string;
    market: string;
    park: string;
  };
  npcs?: Array<
    NpcProfile & {
      pantsColor: string;
      hasGlasses: boolean;
      greyHair: boolean;
      position: { x: number; y: number; z: number };
      rotationY: number;
    }
  >;
}

export class CityScene {
  public readonly scene = new THREE.Scene();
  public readonly camera = new THREE.PerspectiveCamera(62, 16 / 9, 0.1, 220);
  private cityCfg: CityConfig;
  private playerRig: HumanRig3D;
  private playerPos = new THREE.Vector3(0, 0, 12);
  private playerYaw = 0;
  private camYaw = 0;
  private walkPhase = 0;
  private idleT = 0;
  private npcs: CityNpc[] = [];
  private colliders: BoxCollider[] = [];
  private landmarkSpots: Array<{ data: LandmarkData; gem: THREE.Mesh; pos: THREE.Vector3 }> = [];
  private trafficAutos: Array<{ group: THREE.Group; axis: "x" | "z"; speed: number }> = [];
  private activeNpcId: string | null = null;
  private camLookTarget = new THREE.Vector3(0, 1.3, 12);

  constructor(cityId = "jaipur") {
    const allCities = citiesJson as CityConfig[];
    this.cityCfg = allCities.find((c) => c.id === cityId) ?? allCities[0];

    this.scene.background = new THREE.Color(0x93c5fd);
    this.scene.fog = new THREE.Fog(0xfde68a, 42, 140);

    const hemi = new THREE.HemisphereLight(0xfffbeb, 0x78350f, 0.95);
    this.scene.add(hemi);
    const sun = new THREE.DirectionalLight(0xfff7ed, 1.25);
    sun.position.set(22, 36, 18);
    sun.castShadow = true;
    this.scene.add(sun);

    this.buildJaipurCity();
    this.spawnCityNpcs();
    this.spawnLandmarksAndTraffic();

    this.playerRig = buildHumanRig3D({ shirtColor: "#0f766e", pantsColor: "#1e293b" });
    this.playerRig.root.position.copy(this.playerPos);
    this.scene.add(this.playerRig.root);
  }

  public getMinimapState(): {
    x: number;
    z: number;
    yaw: number;
    cityLabel: string;
    npcs: Array<{ x: number; z: number; name: string }>;
  } {
    return {
      x: this.playerPos.x,
      z: this.playerPos.z,
      yaw: this.playerYaw,
      cityLabel: `${this.cityCfg.name} • ${this.cityCfg.language}`,
      npcs: this.npcs.map((n) => ({ x: n.pos.x, z: n.pos.z, name: n.profile.name })),
    };
  }

  private addBuildingCollider(cx: number, cz: number, w: number, d: number): void {
    this.colliders.push({
      minX: cx - w / 2 - 0.45,
      maxX: cx + w / 2 + 0.45,
      minZ: cz - d / 2 - 0.45,
      maxZ: cz + d / 2 + 0.45,
    });
  }

  private buildJaipurCity(): void {
    const pal = this.cityCfg.palette;
    const lm = this.cityCfg.landmarks;
    // Ground + cross roads + sidewalks & zebra crossings
    addBox3D(this.scene, [0, -0.25, 0], [110, 0.5, 110], pal.ground, false);
    // Raised concrete sidewalks
    addBox3D(this.scene, [0, 0.04, 0], [12.5, 0.08, 100], 0xcbd5e1, false);
    addBox3D(this.scene, [0, 0.04, 0], [100, 0.08, 12.5], 0xcbd5e1, false);
    // Asphalt roads
    addBox3D(this.scene, [0, 0.06, 0], [9.5, 0.08, 100], 0x334155, false);
    addBox3D(this.scene, [0, 0.06, 0], [100, 0.08, 9.5], 0x334155, false);
    // Center road lane lines
    addBox3D(this.scene, [0, 0.08, 0], [0.22, 0.06, 96], 0xfbbf24, false);
    addBox3D(this.scene, [0, 0.08, 0], [96, 0.06, 0.22], 0xfbbf24, false);
    // White zebra crossings around central junction
    for (let i = -3; i <= 3; i++) {
      addBox3D(this.scene, [i * 1.15, 0.09, 6.4], [0.55, 0.04, 2.2], 0xf8fafc, false);
      addBox3D(this.scene, [i * 1.15, 0.09, -6.4], [0.55, 0.04, 2.2], 0xf8fafc, false);
      addBox3D(this.scene, [6.4, 0.09, i * 1.15], [2.2, 0.04, 0.55], 0xf8fafc, false);
      addBox3D(this.scene, [-6.4, 0.09, i * 1.15], [2.2, 0.04, 0.55], 0xf8fafc, false);
    }
    // Roadside street lamps
    for (const [lx, lz] of [
      [-6.0, 14],
      [6.0, 14],
      [-6.0, -14],
      [6.0, -14],
      [14, -6.0],
      [-14, 6.0],
    ]) {
      addStreetLamp3D(this.scene, lx, lz);
    }

    // Zone 1: City Railway Station (+Z south) with heritage colonnade & chhatri dome
    addIndianBuilding3D(this.scene, 0, 23, 16, 5.6, 5, pal.stationWall, pal.stationTrim);
    addBox3D(this.scene, [0, 6.0, 23], [8, 1.2, 5.2], pal.stationTrim);
    const chhatri = new THREE.Mesh(
      new THREE.SphereGeometry(1.6, 14, 10, 0, Math.PI * 2, 0, Math.PI * 0.5),
      new THREE.MeshStandardMaterial({ color: pal.stationTrim, roughness: 0.7 })
    );
    chhatri.position.set(0, 6.6, 23);
    this.scene.add(chhatri);
    for (const px of [-6.4, -3.2, 3.2, 6.4]) {
      addBox3D(this.scene, [px, 2.5, 20.3], [0.42, 5.0, 0.42], 0xfed7aa);
    }
    // Yellow tactile platform strip in front of station
    addBox3D(this.scene, [0, 0.09, 19.6], [16, 0.04, 0.45], 0xfacc15, false);
    this.addBuildingCollider(0, 23, 16, 5);
    const stSign = createNameSprite(lm.station, "#7c2d12");
    stSign.position.set(0, 6.4, 20.2);
    stSign.scale.set(4.5, 1.1, 1);
    this.scene.add(stSign);
    addAutoRickshaw3D(this.scene, -10.5, 12.0, 0.4);
    this.addBuildingCollider(-10.5, 12.0, 1.8, 2.4);

    // Zone 2: Chai Stall (+X, -Z) with canopy poles, brass kettle, cups & bench
    addBox3D(this.scene, [15, 0.55, -8.2], [3.6, 1.1, 1.6], 0x78350f);
    addBox3D(this.scene, [15, 2.7, -8.2], [4.0, 0.18, 2.2], 0xea580c);
    for (const [cx, cz] of [
      [13.2, -9.0],
      [16.8, -9.0],
      [13.2, -7.4],
      [16.8, -7.4],
    ]) {
      addBox3D(this.scene, [cx, 1.35, cz], [0.12, 2.7, 0.12], 0x451a03);
    }
    // Brass kettle & kulhad cups on counter
    const kettle = new THREE.Mesh(
      new THREE.CylinderGeometry(0.18, 0.22, 0.34, 12),
      new THREE.MeshStandardMaterial({ color: 0xd97706, metalness: 0.6, roughness: 0.35 })
    );
    kettle.position.set(14.3, 1.27, -8.1);
    this.scene.add(kettle);
    for (const cupX of [15.1, 15.45, 15.8]) {
      const cup = new THREE.Mesh(
        new THREE.CylinderGeometry(0.06, 0.045, 0.12, 10),
        new THREE.MeshStandardMaterial({ color: 0xb45309, roughness: 0.85 })
      );
      cup.position.set(cupX, 1.16, -8.0);
      this.scene.add(cup);
    }
    // Wooden customer bench beside stall
    addBox3D(this.scene, [18.2, 0.42, -8.2], [1.6, 0.12, 0.55], 0x92400e);
    addBox3D(this.scene, [17.6, 0.21, -8.2], [0.12, 0.42, 0.45], 0x451a03);
    addBox3D(this.scene, [18.8, 0.21, -8.2], [0.12, 0.42, 0.45], 0x451a03);
    this.addBuildingCollider(15, -8.2, 3.8, 1.8);
    const chaiSign = createNameSprite(lm.stall, "#9a3412");
    chaiSign.position.set(15, 3.5, -8.2);
    chaiSign.scale.set(3.0, 0.75, 1);
    this.scene.add(chaiSign);

    // Zone 3: City Market (+X, +Z) with shopfront, awning & produce crates
    addIndianBuilding3D(this.scene, 21, 16, 7.5, 4.4, 6.0, pal.marketWall, 0x9f1239);
    addBox3D(this.scene, [17, 0.55, 12.2], [4.2, 1.1, 1.5], 0x15803d);
    addBox3D(this.scene, [17, 2.55, 12.2], [4.4, 0.14, 2.0], 0xf59e0b);
    for (const [mx, mz] of [
      [15.0, 11.4],
      [19.0, 11.4],
      [15.0, 13.0],
      [19.0, 13.0],
    ]) {
      addBox3D(this.scene, [mx, 1.28, mz], [0.1, 2.55, 0.1], 0x78350f);
    }
    // Colorful produce crates & jute sacks on market counter
    addBox3D(this.scene, [15.8, 1.22, 12.2], [0.75, 0.24, 0.75], 0xef4444);
    addBox3D(this.scene, [16.9, 1.22, 12.2], [0.75, 0.24, 0.75], 0x22c55e);
    addBox3D(this.scene, [18.0, 1.22, 12.2], [0.75, 0.24, 0.75], 0xfacc15);
    addBox3D(this.scene, [14.2, 0.3, 12.2], [0.65, 0.6, 0.65], 0xb45309);
    this.addBuildingCollider(21, 16, 7.5, 6.0);
    this.addBuildingCollider(17, 12.2, 4.2, 1.5);
    const mktSign = createNameSprite(lm.market, "#831843");
    mktSign.position.set(18, 4.9, 13);
    mktSign.scale.set(3.6, 0.9, 1);
    this.scene.add(mktSign);

    // Zone 4: Central Park (-X, -Z) with brick walking track, tiered fountain & benches
    addBox3D(this.scene, [-20, 0.02, -16], [20, 0.04, 18], 0x22c55e, false);
    // Brick perimeter walking path
    addBox3D(this.scene, [-20, 0.045, -24], [18, 0.04, 1.6], 0xb45309, false);
    addBox3D(this.scene, [-20, 0.045, -8], [18, 0.04, 1.6], 0xb45309, false);
    addBox3D(this.scene, [-28.2, 0.045, -16], [1.6, 0.04, 16], 0xb45309, false);
    addBox3D(this.scene, [-11.8, 0.045, -16], [1.6, 0.04, 16], 0xb45309, false);
    // Tiered stone fountain
    const fount = new THREE.Mesh(
      new THREE.CylinderGeometry(2.0, 2.2, 0.6, 16),
      new THREE.MeshStandardMaterial({ color: 0xe2e8f0 })
    );
    fount.position.set(-20, 0.3, -16);
    this.scene.add(fount);
    const water = new THREE.Mesh(
      new THREE.CylinderGeometry(1.7, 1.7, 0.2, 16),
      new THREE.MeshStandardMaterial({ color: 0x38bdf8 })
    );
    water.position.set(-20, 0.55, -16);
    this.scene.add(water);
    const fountPillar = new THREE.Mesh(
      new THREE.CylinderGeometry(0.28, 0.38, 1.4, 12),
      new THREE.MeshStandardMaterial({ color: 0xf1f5f9 })
    );
    fountPillar.position.set(-20, 1.1, -16);
    this.scene.add(fountPillar);
    const fountBowl = new THREE.Mesh(
      new THREE.CylinderGeometry(0.85, 0.4, 0.25, 14),
      new THREE.MeshStandardMaterial({ color: 0xe2e8f0 })
    );
    fountBowl.position.set(-20, 1.75, -16);
    this.scene.add(fountBowl);
    this.addBuildingCollider(-20, -16, 4.2, 4.2);

    // Park benches
    for (const [bx, bz] of [
      [-20, -11.5],
      [-20, -20.5],
    ]) {
      addBox3D(this.scene, [bx, 0.42, bz], [2.0, 0.12, 0.6], 0x92400e);
      addBox3D(this.scene, [bx, 0.72, bz + (bz < -16 ? -0.25 : 0.25)], [2.0, 0.42, 0.1], 0x78350f);
    }

    const parkSign = createNameSprite(lm.park, "#14532d");
    parkSign.position.set(-20, 3.5, -16);
    parkSign.scale.set(3.5, 0.85, 1);
    this.scene.add(parkSign);

    for (const [tx, tz] of [
      [-26, -22],
      [-14, -22],
      [-26, -10],
      [-14, -10],
      [-8, 8],
      [8, -16],
    ]) {
      addTree3D(this.scene, tx, tz, 1.2);
    }

    // City Houses with jharokha trims, balconies & doors
    for (const [hx, hz, col] of [
      [-18, 18, pal.houseA],
      [22, -20, pal.houseB],
      [-28, 4, pal.houseC],
    ] as Array<[number, number, number]>) {
      addIndianBuilding3D(this.scene, hx, hz, 8, 5, 6, col, 0x9a3412);
      this.addBuildingCollider(hx, hz, 8, 6);
    }
  }

  private buildStateFallbackNpcs(): Array<
    NpcProfile & {
      pantsColor: string;
      hasGlasses: boolean;
      greyHair: boolean;
      position: { x: number; y: number; z: number };
      rotationY: number;
    }
  > {
    const c = this.cityCfg;
    const greet = c.greeting ?? {
      hindi: `नमस्ते! ${c.name} में स्वागत है!`,
      romanized: `Namaste! ${c.name} mein swagat hai!`,
      english: `Hello! Welcome to ${c.name}!`,
    };
    const item = c.stallItem ?? "Chai";
    return [
      {
        id: `${c.id}_stall`,
        name: `${c.name} Vendor`,
        description: `Friendly ${item} vendor in ${c.name}, ${c.state}`,
        location: c.landmarks.stall,
        personality: "Warm, welcoming",
        teaches: `${c.language} greetings & ordering ${item}`,
        shirtColor: "#f97316",
        pantsColor: "#1e293b",
        gender: "male",
        voicePitch: 0.70,
        hasGlasses: false,
        greyHair: false,
        position: { x: 14.0, y: 0.0, z: -6.0 },
        rotationY: -0.6,
        greeting: greet,
        turns: [
          {
            options: [
              {
                hindi: greet.hindi,
                romanized: `Ek ${item} please (${greet.romanized})`,
                english: `Repeat greeting & order ${item}`,
                correct: true,
                replyHindi: `${greet.hindi} — ₹20!`,
                replyRomanized: `${greet.romanized} — 20 rupees!`,
                replyEnglish: `Here is your ${item} — 20 rupees!`,
                newWords: [
                  { word: greet.hindi.split(" ")[0], romanized: greet.romanized.split(" ")[0], meaning: `Greeting (${c.language})` },
                ],
              },
            ],
          },
        ],
      },
      {
        id: `${c.id}_guide`,
        name: "Local Guide",
        description: `Helpful ${c.state} local outside ${c.landmarks.station}`,
        location: c.landmarks.station,
        personality: "Helpful, proud of local culture",
        teaches: `${c.language} directions & travel`,
        shirtColor: "#16a34a",
        pantsColor: "#334155",
        gender: "male",
        voicePitch: 0.74,
        hasGlasses: true,
        greyHair: false,
        position: { x: -7.5, y: 0.0, z: 12.0 },
        rotationY: 0.4,
        greeting: {
          hindi: `${greet.hindi}`,
          romanized: `${greet.romanized}`,
          english: `Welcome to ${c.name}, ${c.state}! Where would you like to go?`,
        },
        turns: [
          {
            options: [
              {
                hindi: `${c.landmarks.park} / ${c.landmarks.market}`,
                romanized: `${c.landmarks.park} kahan hai?`,
                english: `Ask directions to ${c.landmarks.park}`,
                correct: true,
                replyHindi: `${c.landmarks.park} seedhe aage left mein hai!`,
                replyRomanized: `${c.landmarks.park} is straight ahead on the left!`,
                replyEnglish: `${c.landmarks.park} is straight ahead on your left!`,
              },
            ],
          },
        ],
      },
      {
        id: `${c.id}_park`,
        name: "Ananya",
        description: `University student practicing ${c.language} in ${c.landmarks.park}`,
        location: c.landmarks.park,
        personality: "Friendly, encouraging",
        teaches: `Casual ${c.language} conversation`,
        shirtColor: "#ec4899",
        pantsColor: "#1e293b",
        gender: "female",
        voicePitch: 1.06,
        hasGlasses: false,
        greyHair: false,
        position: { x: -18.0, y: 0.0, z: -14.0 },
        rotationY: 0.8,
        greeting: greet,
        turns: [
          {
            options: [
              {
                hindi: `मैं ${c.language} सीख रहा हूँ`,
                romanized: `I am learning ${c.language}!`,
                english: `Say you are learning ${c.language}`,
                correct: true,
                replyHindi: `Bahut accha! ${greet.hindi}`,
                replyRomanized: `Awesome! Keep practicing ${c.language}!`,
                replyEnglish: `Awesome! Keep practicing ${c.language} in ${c.name}!`,
              },
            ],
          },
        ],
      },
    ];
  }

  private spawnCityNpcs(): void {
    const rawList =
      this.cityCfg.id === "jaipur"
        ? (
            npcsJson as Array<
              NpcProfile & {
                pantsColor: string;
                hasGlasses: boolean;
                greyHair: boolean;
                position: { x: number; y: number; z: number };
                rotationY: number;
                isTrainPassenger?: boolean;
              }
            >
          ).filter((n) => !n.isTrainPassenger)
        : this.cityCfg.npcs && this.cityCfg.npcs.length > 0
        ? this.cityCfg.npcs
        : this.buildStateFallbackNpcs();

    for (const n of rawList) {
      const profileWithLang: NpcProfile = {
        ...n,
        langCode: this.cityCfg.langCode,
        city: this.cityCfg.name,
        language: this.cityCfg.language,
      };
      const rig = buildHumanRig3D({
        shirtColor: n.shirtColor,
        pantsColor: n.pantsColor,
        hasGlasses: n.hasGlasses,
        greyHair: n.greyHair,
      });
      rig.root.position.set(n.position.x, 0, n.position.z);
      rig.root.rotation.y = n.rotationY;
      const tag = createNameSprite(`${n.name} [E]`);
      tag.position.set(0, 2.25, 0);
      rig.root.add(tag);
      this.scene.add(rig.root);
      this.npcs.push({
        profile: profileWithLang,
        rig,
        pos: new THREE.Vector3(n.position.x, 0, n.position.z),
        baseY: 0,
        defaultRotationY: n.rotationY,
        zoneLabel: `${this.cityCfg.name} • ${n.location}`,
      });
    }
  }

  public startConversation(npcId: string): void {
    this.activeNpcId = npcId;
  }

  public endConversation(): void {
    if (this.activeNpcId) {
      const npc = this.npcs.find((n) => n.profile.id === this.activeNpcId);
      if (npc) resetHumanPose(npc.rig, false);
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

  private isBlocked(x: number, z: number): boolean {
    if (Math.abs(x) > 45 || Math.abs(z) > 45) return true;
    for (const c of this.colliders) {
      if (x >= c.minX && x <= c.maxX && z >= c.minZ && z <= c.maxZ) return true;
    }
    return false;
  }

  private spawnLandmarksAndTraffic(): void {
    const c = this.cityCfg;
    const preset = (landmarksJson as Record<string, LandmarkData[]>)[c.id];
    const greet = c.greeting ?? {
      hindi: `नमस्ते! ${c.name}`,
      romanized: `Namaste! ${c.name}`,
      english: `Welcome to ${c.name}`,
    };
    const list: LandmarkData[] =
      preset && preset.length > 0
        ? preset
        : [
            {
              id: `${c.id}_station`,
              title: c.landmarks.station,
              fact: `${c.landmarks.station} is the main rail gateway to ${c.name}, ${c.state}.`,
              phrase: greet.hindi,
              romanized: greet.romanized,
              english: greet.english,
              x: -3.8,
              z: 18.2,
            },
            {
              id: `${c.id}_stall`,
              title: c.landmarks.stall,
              fact: `${c.stallItem ?? "Local snacks"} is a beloved street favorite across ${c.state}.`,
              phrase: greet.hindi,
              romanized: `${c.stallItem ?? "Chai"} please (${greet.romanized})`,
              english: `Greet locals & order ${c.stallItem ?? "snacks"} in ${c.language}`,
              x: 11.2,
              z: -6.0,
            },
            {
              id: `${c.id}_market`,
              title: c.landmarks.market,
              fact: `${c.landmarks.market} is ${c.name}'s lively shopping bazaar for local crafts and spices.`,
              phrase: greet.hindi,
              romanized: greet.romanized,
              english: `Practice ${c.language} while shopping in ${c.state}`,
              x: 13.5,
              z: 12.0,
            },
            {
              id: `${c.id}_park`,
              title: c.landmarks.park,
              fact: `${c.landmarks.park} is a popular green hangout spot in ${c.name}, ${c.state}.`,
              phrase: greet.hindi,
              romanized: greet.romanized,
              english: `Meet locals in ${c.landmarks.park}`,
              x: -16.2,
              z: -15.5,
            },
          ];

    for (const item of list) {
      const lmData: LandmarkData = { ...item, langCode: this.cityCfg.langCode };
      // Stone kiosk pedestal + floating glowing diamond
      addBox3D(this.scene, [lmData.x, 0.55, lmData.z], [0.55, 1.1, 0.55], 0x334155);
      addBox3D(this.scene, [lmData.x, 1.12, lmData.z], [0.68, 0.1, 0.68], 0xfbbf24);
      const gem = new THREE.Mesh(
        new THREE.OctahedronGeometry(0.24, 0),
        new THREE.MeshStandardMaterial({
          color: 0x14b8a6,
          emissive: 0x0d9488,
          emissiveIntensity: 0.55,
          roughness: 0.2,
          metalness: 0.3,
        })
      );
      gem.position.set(lmData.x, 1.62, lmData.z);
      this.scene.add(gem);

      const tag = createNameSprite(`${lmData.title} [E]`, "#0f766e");
      tag.position.set(lmData.x, 2.25, lmData.z);
      tag.scale.set(2.1, 0.52, 1);
      this.scene.add(tag);

      this.addBuildingCollider(lmData.x, lmData.z, 0.75, 0.75);
      this.landmarkSpots.push({
        data: lmData,
        gem,
        pos: new THREE.Vector3(lmData.x, 0, lmData.z),
      });
    }

    // Two ambient auto-rickshaws driving along the main cross roads
    const autoNS = addAutoRickshaw3D(this.scene, 2.4, -26, 0);
    const autoEW = addAutoRickshaw3D(this.scene, -28, -2.4, Math.PI / 2);
    this.trafficAutos.push({ group: autoNS, axis: "z", speed: 4.8 });
    this.trafficAutos.push({ group: autoEW, axis: "x", speed: 4.2 });
  }

  public update(
    dt: number,
    input: InputManager,
    callbacks: {
      onZoneChange: (zone: string) => void;
      onPrompt: (txt: string) => void;
      onOpenDialogue: (npc: NpcProfile) => void;
      onOpenLandmark?: (lm: LandmarkData) => void;
    }
  ): void {
    this.idleT += dt * 2.5;
    for (let i = 0; i < this.landmarkSpots.length; i++) {
      const spot = this.landmarkSpots[i];
      spot.gem.rotation.y += dt * 1.8;
      spot.gem.position.y = 1.62 + Math.sin(this.idleT + i) * 0.12;
    }
    for (const auto of this.trafficAutos) {
      const distToPlayer = auto.group.position.distanceTo(this.playerPos);
      if (distToPlayer > 3.2) {
        if (auto.axis === "z") {
          auto.group.position.z += auto.speed * dt;
          if (auto.group.position.z > 42) auto.group.position.z = -42;
        } else {
          auto.group.position.x += auto.speed * dt;
          if (auto.group.position.x > 42) auto.group.position.x = -42;
        }
      }
    }
    const activeNpc = this.activeNpcId
      ? this.npcs.find((n) => n.profile.id === this.activeNpcId) ?? null
      : null;

    for (let i = 0; i < this.npcs.length; i++) {
      const npc = this.npcs[i];
      if (activeNpc && npc === activeNpc) {
        npc.rig.root.position.y = npc.baseY;
      } else {
        npc.rig.root.position.y = npc.baseY + Math.sin(this.idleT + i) * 0.02;
        npc.rig.root.rotation.y = this.lerpAngle(npc.rig.root.rotation.y, npc.defaultRotationY, Math.min(1, dt * 4));
      }
    }

    if (activeNpc) {
      // GTA-style face-to-face conversation: turn both characters toward each other
      const toNpcX = activeNpc.pos.x - this.playerPos.x;
      const toNpcZ = activeNpc.pos.z - this.playerPos.z;
      const targetPlayerYaw = Math.atan2(-toNpcX, -toNpcZ);
      const targetNpcYaw = Math.atan2(toNpcX, toNpcZ);
      this.playerYaw = this.lerpAngle(this.playerYaw, targetPlayerYaw, Math.min(1, dt * 10));
      activeNpc.rig.root.rotation.y = this.lerpAngle(activeNpc.rig.root.rotation.y, targetNpcYaw, Math.min(1, dt * 10));

      this.playerRig.leftLeg.rotation.x *= 0.8;
      this.playerRig.rightLeg.rotation.x *= 0.8;
      this.playerRig.root.position.copy(this.playerPos);
      this.playerRig.root.rotation.y = this.playerYaw;

      // Animate NPC talking (lip sync + head nods + hand gestures) & player listening
      animateHumanConversationPose(activeNpc.rig, this.idleT, SpeechManager.isSpeaking(), false);
      animateHumanConversationPose(this.playerRig, this.idleT + 1.2, false, false);

      // Cinematic GTA over-the-shoulder two-shot framing (characters stay in upper frame above dialogue bar)
      const dir = new THREE.Vector3(toNpcX, 0, toNpcZ);
      if (dir.lengthSq() < 0.001) dir.set(0, 0, -1);
      dir.normalize();
      const right = new THREE.Vector3(-dir.z, 0, dir.x);
      const camTarget = new THREE.Vector3()
        .copy(this.playerPos)
        .addScaledVector(dir, -1.35)
        .addScaledVector(right, 1.35);
      camTarget.y = 1.62;

      const focusPoint = new THREE.Vector3()
        .copy(this.playerPos)
        .multiplyScalar(0.32)
        .addScaledVector(activeNpc.pos, 0.68);
      focusPoint.y = 1.26;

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
      this.camYaw -= lookDx * 0.0055;
    }

    const mv = input.getMoveVector();
    const speed = 6.4;
    if (Math.hypot(mv.x, mv.y) > 0.05) {
      const fwdX = -Math.sin(this.camYaw);
      const fwdZ = -Math.cos(this.camYaw);
      const rightX = Math.cos(this.camYaw);
      const rightZ = -Math.sin(this.camYaw);
      const moveX = rightX * mv.x - fwdX * mv.y;
      const moveZ = rightZ * mv.x - fwdZ * mv.y;

      const nx = this.playerPos.x + moveX * speed * dt;
      const nz = this.playerPos.z + moveZ * speed * dt;
      if (!this.isBlocked(nx, this.playerPos.z)) this.playerPos.x = nx;
      if (!this.isBlocked(this.playerPos.x, nz)) this.playerPos.z = nz;

      const targetYaw = Math.atan2(-moveX, -moveZ);
      this.playerYaw = this.lerpAngle(this.playerYaw, targetYaw, Math.min(1, dt * 12));

      this.walkPhase += dt * 11;
      const sw = Math.sin(this.walkPhase) * 0.5;
      this.playerRig.leftLeg.rotation.x = sw;
      this.playerRig.rightLeg.rotation.x = -sw;
      this.playerRig.leftArm.rotation.x = -sw * 0.65;
      this.playerRig.rightArm.rotation.x = sw * 0.65;
    } else {
      this.playerRig.leftLeg.rotation.x *= 0.84;
      this.playerRig.rightLeg.rotation.x *= 0.84;
      this.playerRig.leftArm.rotation.x *= 0.84;
      this.playerRig.rightArm.rotation.x *= 0.84;
    }

    this.playerRig.root.position.copy(this.playerPos);
    this.playerRig.root.rotation.y = this.playerYaw;

    // Smooth camera follow
    const camDist = 6.2;
    const camTarget = new THREE.Vector3(
      this.playerPos.x + Math.sin(this.camYaw) * camDist,
      4.4,
      this.playerPos.z + Math.cos(this.camYaw) * camDist
    );
    this.camera.position.lerp(camTarget, Math.min(1, dt * 7.5));
    this.camLookTarget.lerp(new THREE.Vector3(this.playerPos.x, 1.3, this.playerPos.z), Math.min(1, dt * 9));
    this.camera.lookAt(this.camLookTarget);

    // Zone indicator
    const lm = this.cityCfg.landmarks;
    if (this.playerPos.x < -10 && this.playerPos.z < -6) {
      callbacks.onZoneChange(`${this.cityCfg.name} • ${lm.park}`);
    } else if (this.playerPos.x > 10 && this.playerPos.z > 6) {
      callbacks.onZoneChange(`${this.cityCfg.name} • ${lm.market}`);
    } else if (this.playerPos.x > 8 && this.playerPos.z < 0) {
      callbacks.onZoneChange(`${this.cityCfg.name} • ${lm.stall}`);
    } else {
      callbacks.onZoneChange(`${this.cityCfg.name} • ${lm.station}`);
    }

    // Nearest NPC
    let nearest: CityNpc | null = null;
    let bestDist = 3.2;
    for (const n of this.npcs) {
      const d = this.playerPos.distanceTo(n.pos);
      if (d < bestDist) {
        bestDist = d;
        nearest = n;
      }
    }

    if (nearest) {
      callbacks.onPrompt(`Talk to ${nearest.profile.name} (${nearest.profile.location}) [E]`);
      input.setTouchInteractLabel("TALK", true);
      if (input.consumeInteract()) {
        callbacks.onOpenDialogue(nearest.profile);
      }
    } else {
      let nearestLm: LandmarkData | null = null;
      let bestLmDist = 2.6;
      for (const spot of this.landmarkSpots) {
        const d = this.playerPos.distanceTo(spot.pos);
        if (d < bestLmDist) {
          bestLmDist = d;
          nearestLm = spot.data;
        }
      }
      if (nearestLm) {
        callbacks.onPrompt(`Read ${nearestLm.title} [E]`);
        input.setTouchInteractLabel("READ", true);
        if (input.consumeInteract()) {
          callbacks.onOpenLandmark?.(nearestLm);
        }
      } else {
        callbacks.onPrompt("");
        input.setTouchInteractLabel("TALK", false);
        input.consumeInteract();
      }
    }
  }
}
