import {
  Award,
  BookOpen,
  Check,
  Circle,
  Coffee,
  Globe,
  Heart,
  Library,
  Lightbulb,
  MapPin,
  Maximize2,
  Menu,
  MessageCircle,
  Mic,
  Send,
  Settings,
  ShoppingBag,
  Sparkles,
  TrainFront,
  Volume2,
  VolumeX,
  X,
  createElement,
  type IconNode,
} from "lucide";

const ICON_MAP: Record<string, IconNode> = {
  train: TrainFront,
  "book-open": BookOpen,
  settings: Settings,
  volume: Volume2,
  "volume-x": VolumeX,
  mic: Mic,
  heart: Heart,
  lightbulb: Lightbulb,
  maximize: Maximize2,
  menu: Menu,
  check: Check,
  circle: Circle,
  award: Award,
  coffee: Coffee,
  "shopping-bag": ShoppingBag,
  "message-circle": MessageCircle,
  library: Library,
  sparkles: Sparkles,
  x: X,
  send: Send,
  "map-pin": MapPin,
  globe: Globe,
};

export function createIcon(name: string, size = 16, color = "currentColor"): HTMLSpanElement {
  const span = document.createElement("span");
  span.className = "lucide-icon";
  const node = ICON_MAP[name] ?? Circle;
  const svg = createElement(node);
  svg.setAttribute("width", String(size));
  svg.setAttribute("height", String(size));
  svg.setAttribute("stroke", color);
  span.appendChild(svg);
  return span;
}
