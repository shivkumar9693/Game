import "./style.css";
import * as THREE from "three";
import citiesJson from "./data/cities.json";
import { CityScene } from "./scenes/CityScene";
import { MenuScene } from "./scenes/MenuScene";
import { PassportScene } from "./scenes/PassportScene";
import { TrainScene } from "./scenes/TrainScene";
import { AudioManager } from "./systems/AudioManager";
import { InputManager } from "./systems/InputManager";
import { SaveManager } from "./systems/SaveManager";
import { ScaleManager } from "./systems/ScaleManager";
import { DialogueBox } from "./ui/DialogueBox";
import { Hud } from "./ui/Hud";
import { LandmarkPopup } from "./ui/LandmarkPopup";
import { Minimap } from "./ui/Minimap";

const canvas = document.getElementById("game-canvas") as HTMLCanvasElement;
const stageEl = document.getElementById("game-stage") as HTMLElement;
const uiRoot = document.getElementById("ui-layer") as HTMLElement;

const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
renderer.shadowMap.enabled = true;
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));

function resizeRenderer(): void {
  const w = stageEl.clientWidth || 1280;
  const h = stageEl.clientHeight || 720;
  renderer.setSize(w, h, false);
  if (trainScene) {
    trainScene.camera.aspect = w / h;
    trainScene.camera.updateProjectionMatrix();
  }
  if (cityScene) {
    cityScene.camera.aspect = w / h;
    cityScene.camera.updateProjectionMatrix();
  }
  if (menuPreviewScene) {
    menuPreviewScene.camera.aspect = w / h;
    menuPreviewScene.camera.updateProjectionMatrix();
  }
}

let isPaused = false;
let currentMode: "menu" | "train" | "city" = "menu";
let activeCityId = "jaipur";
let trainScene: TrainScene | null = null;
let cityScene: CityScene | null = null;
let menuPreviewScene: CityScene | null = null;
let menuOrbitAngle = 0.4;

const scaleManager = new ScaleManager((portraitPaused) => {
  isPaused = portraitPaused;
  AudioManager.setPaused(portraitPaused);
});

const inputManager = new InputManager(uiRoot, stageEl);
inputManager.setEnabled(false);

const hud = new Hud(uiRoot, scaleManager, {
  onPassport: () => {
    inputManager.setEnabled(false);
    minimap.setVisible(false);
    passportScene.open(() => {
      hud.refresh();
      if (currentMode === "city" && !dialogueBox.isOpen()) {
        minimap.setVisible(true);
      }
      if (currentMode !== "menu" && !dialogueBox.isOpen()) {
        inputManager.setEnabled(true);
      }
    });
  },
  onMenu: () => openMenu(),
  onInteract: () => {
    // Handled via prompt button click
    window.dispatchEvent(new KeyboardEvent("keydown", { code: "KeyE" }));
  },
});
hud.setVisible(false);

const minimap = new Minimap(uiRoot);
const landmarkPopup = new LandmarkPopup(uiRoot);
const passportScene = new PassportScene(uiRoot);
const dialogueBox = new DialogueBox(uiRoot, (toast) => {
  hud.showToast(toast);
  hud.refresh();
});

const menuScene = new MenuScene(uiRoot, scaleManager, {
  onStartGame: (cityId) => startTrainScene(cityId),
  onOpenPassport: () => {
    passportScene.open(() => menuScene.show());
  },
});

function openMenu(): void {
  dialogueBox.close();
  landmarkPopup.close();
  passportScene.close();
  trainScene?.dispose();
  trainScene = null;
  cityScene = null;
  if (!menuPreviewScene) {
    menuPreviewScene = new CityScene("jaipur");
  }
  currentMode = "menu";
  hud.setVisible(false);
  minimap.setVisible(false);
  inputManager.setEnabled(false);
  resizeRenderer();
  menuScene.show();
}

function startTrainScene(cityId = activeCityId): void {
  activeCityId = cityId;
  const cityCfg = (citiesJson as Array<{ id: string; name: string; trainName: string }>).find(
    (c) => c.id === cityId
  );
  trainScene?.dispose();
  cityScene = null;
  menuPreviewScene = null;
  trainScene = new TrainScene(cityId);
  currentMode = "train";
  hud.setVisible(true);
  minimap.setVisible(false);
  hud.setZone(cityCfg?.trainName ?? "Delhi -> Jaipur Express");
  hud.refresh();
  inputManager.setEnabled(true);
  resizeRenderer();
}

function startCityScene(): void {
  const cityCfg = (citiesJson as Array<{ id: string; name: string; language: string; landmarks: { station: string } }>).find(
    (c) => c.id === activeCityId
  );
  const cityName = cityCfg?.name ?? "Jaipur";
  trainScene?.dispose();
  trainScene = null;
  menuPreviewScene = null;
  cityScene = new CityScene(activeCityId);
  currentMode = "city";
  const save = SaveManager.load();
  if (!save.citiesVisited.includes(cityName)) {
    save.citiesVisited.push(cityName);
    SaveManager.save();
  }
  hud.setVisible(true);
  minimap.setVisible(true, `${cityName} • ${cityCfg?.language ?? "Hindi"}`);
  hud.setZone(`${cityName} • ${cityCfg?.landmarks.station ?? "Railway Station"}`);
  hud.showToast(`Arrived in ${cityName}! Explore 4 zones & talk to locals!`);
  hud.refresh();
  inputManager.setEnabled(true);
  resizeRenderer();
}

window.addEventListener("resize", resizeRenderer);
document.addEventListener("visibilitychange", () => {
  const hidden = document.hidden;
  isPaused = hidden || scaleManager.isPortrait();
  AudioManager.setPaused(isPaused);
});

if ("serviceWorker" in navigator) {
  navigator.serviceWorker.register("/sw.js").catch(() => {});
}

// 60 FPS capped main loop
let lastTime = performance.now();
const minFrameMs = 1000 / 60;

function animate(now: number): void {
  requestAnimationFrame(animate);
  const elapsedMs = now - lastTime;
  if (elapsedMs < minFrameMs * 0.9) return;
  const dt = Math.min(0.05, elapsedMs / 1000);
  lastTime = now;

  if (isPaused) return;
  if (inputManager.consumeEscape()) {
    if (dialogueBox.isOpen()) {
      dialogueBox.close(false);
    } else if (landmarkPopup.isOpen()) {
      landmarkPopup.close();
    } else if (currentMode !== "menu") {
      openMenu();
    }
  }

  if (currentMode === "train" && trainScene) {
    trainScene.update(dt, inputManager, {
      onPrompt: (txt) => hud.setPrompt(txt),
      onOpenDialogue: (npc) => {
        inputManager.setEnabled(false);
        trainScene?.startConversation(npc.id);
        dialogueBox.open(npc, () => {
          trainScene?.endConversation();
          trainScene?.markFirstConversationComplete();
          hud.refresh();
          inputManager.setEnabled(true);
        });
      },
      onArriveCity: () => {
        hud.showToast("Arriving in Jaipur...");
        setTimeout(() => startCityScene(), 900);
      },
    });
    renderer.render(trainScene.scene, trainScene.camera);
  } else if (currentMode === "city" && cityScene) {
    cityScene.update(dt, inputManager, {
      onZoneChange: (z) => hud.setZone(z),
      onPrompt: (txt) => hud.setPrompt(txt),
      onOpenDialogue: (npc) => {
        inputManager.setEnabled(false);
        minimap.setVisible(false);
        cityScene?.startConversation(npc.id);
        dialogueBox.open(npc, () => {
          cityScene?.endConversation();
          minimap.setVisible(true, cityScene?.getMinimapState().cityLabel ?? "RADAR");
          hud.refresh();
          inputManager.setEnabled(true);
        });
      },
      onOpenLandmark: (lm) => {
        inputManager.setEnabled(false);
        minimap.setVisible(false);
        landmarkPopup.open(
          lm,
          (toast) => {
            hud.showToast(toast);
            hud.refresh();
          },
          () => {
            minimap.setVisible(true, cityScene?.getMinimapState().cityLabel ?? "RADAR");
            hud.refresh();
            inputManager.setEnabled(true);
          }
        );
      },
    });
    const mm = cityScene.getMinimapState();
    minimap.update(mm.x, mm.z, mm.yaw, mm.npcs);
    renderer.render(cityScene.scene, cityScene.camera);
  } else if (menuPreviewScene) {
    menuOrbitAngle += dt * 0.14;
    menuPreviewScene.camera.position.set(
      Math.sin(menuOrbitAngle) * 26,
      11.5,
      Math.cos(menuOrbitAngle) * 26
    );
    menuPreviewScene.camera.lookAt(0, 1.5, 2);
    renderer.render(menuPreviewScene.scene, menuPreviewScene.camera);
  } else {
    renderer.setClearColor(0x0f172a, 1);
    renderer.clear();
  }
}

resizeRenderer();
openMenu();
requestAnimationFrame(animate);
