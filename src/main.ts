import "./style.css";
import * as THREE from "three";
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
    passportScene.open(() => {
      hud.refresh();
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

const passportScene = new PassportScene(uiRoot);
const dialogueBox = new DialogueBox(uiRoot, (toast) => {
  hud.showToast(toast);
  hud.refresh();
});

const menuScene = new MenuScene(uiRoot, scaleManager, {
  onStartGame: () => startTrainScene(),
  onOpenPassport: () => {
    passportScene.open(() => menuScene.show());
  },
});

function openMenu(): void {
  dialogueBox.close();
  passportScene.close();
  trainScene?.dispose();
  trainScene = null;
  cityScene = null;
  if (!menuPreviewScene) {
    menuPreviewScene = new CityScene();
  }
  currentMode = "menu";
  hud.setVisible(false);
  inputManager.setEnabled(false);
  resizeRenderer();
  menuScene.show();
}

function startTrainScene(): void {
  trainScene?.dispose();
  cityScene = null;
  menuPreviewScene = null;
  trainScene = new TrainScene();
  currentMode = "train";
  hud.setVisible(true);
  hud.setZone("Delhi -> Jaipur Express");
  hud.refresh();
  inputManager.setEnabled(true);
  resizeRenderer();
}

function startCityScene(): void {
  trainScene?.dispose();
  trainScene = null;
  menuPreviewScene = null;
  cityScene = new CityScene();
  currentMode = "city";
  const save = SaveManager.load();
  if (!save.citiesVisited.includes("Jaipur")) {
    save.citiesVisited.push("Jaipur");
    SaveManager.save();
  }
  hud.setVisible(true);
  hud.setZone("Jaipur • Railway Station");
  hud.showToast("Arrived in Jaipur! Explore 4 zones & talk to 5 locals!");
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
        cityScene?.startConversation(npc.id);
        dialogueBox.open(npc, () => {
          cityScene?.endConversation();
          hud.refresh();
          inputManager.setEnabled(true);
        });
      },
    });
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
