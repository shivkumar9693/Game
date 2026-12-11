# Gully Life & Royale — Official Game Guide (Docs)

Welcome to **Gully Royale / Desi Story Mode**! This guide is attached directly inside the game (**GUIDE [H]**) so you can check controls, story chapters, and features anytime.

---

## 1. Two Game Modes
1. **STORY MODE (3D — FPP / TPP)**:
   - Start at **Patna Junction Railway Station** in Bihar.
   - Choose any **Indian State & City** to travel to.
   - Ride the **running Indian Train** — interact with **Paani Bottle (₹20)**, **Chips (₹20)**, and **Chai (₹10)** sellers in Hindi chat & voice!
   - Arrive in your chosen city (with state-specific landmarks on your map!).
   - Find a **PG (Paying Guest)**, talk to the **PG Owner**, bargain the rent, and move into your room.
   - Roam freely, pick up a **Cricket Bat** or **Chappal**, check the **City Map (`M`)** for **Street Fights (Lafda)** where 3–4 people are fighting with funny Indian voices, and jump in to beat anyone you want!
2. **BATTLE ROYALE (2D)**:
   - Classic 2.5D top-down survival in **Railway Colony** vs 19 funny desi bots (`Easy`, `Medium`, `Hard`).

---

## 2. Controls (3D Story Mode)
| Action | Desktop | Mobile / UI |
|---|---|---|
| Move | `W A S D` / Arrow Keys | Left Virtual Joystick |
| Look Around | Move Mouse (click scene to lock mouse, `Esc` to unlock) | Swipe / Camera |
| Switch **FPP / TPP** | **`V`** key | **FPP / TPP** button |
| Interact / Talk / Pick Up | **`E`** key | **TALK / PICK** button |
| Swing / Punch / Beat | **Left Mouse Click** | **BEAT** button |
| Switch Fist / Bat / Foot Chappal | `1` (Fist), `2` (Bat), `C` or `3` (Take Chappal off Foot) | **CHAPPAL [C]** button |
| Open City Map | **`M`** key | Tap Mini-Map |
| Open This Guide | **`H`** key | **GUIDE** button |

---

## 3. Story Chapters & Tips
- **Chapter 1 — Patna Junction**: Walk up to the **Ticket Counter** (`E`) to choose your destination among all Indian states & cities, then board the train.
- **Chapter 2 — Train Journey**: Look out the windows at the moving scenery. Walk up to the **Paani Seller** or **Chips Seller** (`E`) and type in Hindi/Hinglish (e.g. `"paani do"`, `"15 me do"`, `"chips chahiye"`)! You can wait for arrival or press **Arrive Now** once you're done chatting.
- **Chapter 3 — Your New City & PG**: Open the **Map (`M`)** to see the **PG House**, **Bazaar**, **City Landmark**, and live **Street Fight** hotspots! Talk to the **PG Owner** about Wi-Fi, mess food, bathroom, student discount, and pay rent, then visit **Street Fights** with your Cricket Bat for funny Indian voice reactions!

---

## 4. Optional Free AI Chat (Gemini API)
The game works **100% offline** out of the box. If you also want the **PG Owner**, **Train Vendors**, and **Bazaar Bhaiya** to answer *any* open-ended Hinglish question with live AI:
1. Get a free API key from **Google AI Studio** (`https://aistudio.google.com/apikey` — ₹0 free tier).
2. Copy `.env.example` to `.env` in the project root and paste:
   `GEMINI_API_KEY=your_free_key_here`
3. Restart the game — the chat header will show **`● Gemini AI Live`**!
