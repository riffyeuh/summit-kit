# 🏔️ Summit Kit - Roblox Mountain Map Kit

Kit lengkap untuk membuat game pendakian gunung (obby/summit) di Roblox. Termasuk sistem checkpoint, leaderboard, coil (speed boost), rebirth, trail, dan GUI.

## 📋 Fitur

| Fitur | Deskripsi |
|-------|-----------|
| **Checkpoint System** | Sistem stage progresif, respawn di checkpoint terakhir |
| **Summit Detection** | Deteksi pemain di puncak, reward coins, tracking waktu |
| **Leaderboard** | Physical board + global ranking via OrderedDataStore |
| **Speed Coils** | 4 jenis coil: Speed, Super Speed, Mega Speed, Gravity |
| **Rebirth System** | Reset progress untuk permanent speed bonus |
| **Trail System** | Trail warna berubah berdasarkan milestone summit |
| **GUI** | Stage display, notifikasi, summit celebration overlay |
| **DataStore** | Auto-save, leaderstats, data persistence |

## 📁 Struktur Project

```
src/
├── ServerScriptService/
│   └── SummitKit/
│       ├── Init.server.lua        -- Entry point (main script)
│       ├── Config.lua             -- Semua konfigurasi
│       ├── DataManager.lua        -- DataStore & player data
│       ├── CheckpointManager.lua  -- Sistem checkpoint/stage
│       ├── SummitManager.lua      -- Deteksi summit & reward
│       ├── CoilManager.lua        -- Speed coil system
│       ├── LeaderboardManager.lua -- Leaderboard fisik & global
│       ├── RebirthManager.lua     -- Sistem rebirth
│       └── TrailManager.lua       -- Trail berdasarkan milestone
└── StarterGui/
    └── SummitKitGUI/
        └── StageDisplay.client.lua -- Client GUI (stage, notif, rebirth)
```

## 🚀 Cara Setup di Roblox Studio

### 1. Import Scripts

Masukkan file sesuai lokasi:
- Semua file di `src/ServerScriptService/SummitKit/` → masuk ke **ServerScriptService** sebagai folder "SummitKit"
- File di `src/StarterGui/SummitKitGUI/` → masuk ke **StarterGui** sebagai folder "SummitKitGUI"

### 2. Setup Workspace

Buat struktur berikut di **Workspace**:

```
Workspace/
├── Checkpoints/          -- Folder berisi checkpoint parts
│   ├── Checkpoint_1      -- Part (di base/start)
│   ├── Checkpoint_2      -- Part
│   ├── Checkpoint_3      -- Part
│   └── ... dst
├── SummitPart            -- Part di puncak gunung (trigger summit)
├── CoilGivers/           -- Folder berisi coil giver parts
│   ├── SpeedCoil         -- Part (atau tambah StringValue "CoilType")
│   ├── SuperSpeedCoil    -- Part
│   ├── MegaSpeedCoil     -- Part
│   └── GravityCoil       -- Part
└── LeaderboardPart       -- Part untuk SurfaceGui leaderboard (opsional)
```

### 3. Checkpoint Parts

- Buat Part/Block di setiap titik checkpoint
- Beri nama format: `Checkpoint_1`, `Checkpoint_2`, `Checkpoint_3`, dst.
- Taruh dalam folder **"Checkpoints"** di Workspace
- Pemain harus melewati checkpoint berurutan (1 → 2 → 3 → ...)

### 4. Summit Part

- Buat Part di puncak gunung
- Beri nama: **"SummitPart"**
- Letakkan di Workspace (bukan di dalam folder)
- Saat pemain menyentuh part ini = SUMMIT!

### 5. Coil Givers

- Buat Part untuk setiap coil giver
- Beri nama sesuai coil ID: `SpeedCoil`, `SuperSpeedCoil`, `MegaSpeedCoil`, `GravityCoil`
- ATAU: tambah StringValue bernama "CoilType" dengan value = coil ID
- Taruh dalam folder **"CoilGivers"** di Workspace
- Part akan otomatis animated dan labeled

### 6. Leaderboard (Opsional)

- Buat Part besar (misal 12x8x1) di lobby area
- Beri nama: **"LeaderboardPart"**
- Jika tidak dibuat, akan otomatis di-generate

## ⚙️ Konfigurasi

Edit `Config.lua` untuk menyesuaikan game:

```lua
-- Reward per summit
Config.SummitRewardCoins = 100

-- Rebirth cost (meningkat per rebirth)
Config.RebirthCost = 10 -- Cost = 10 * (rebirths + 1)

-- Speed bonus per rebirth
Config.RebirthSpeedBonus = 2

-- Coil speeds
Config.Coils["SpeedCoil"].WalkSpeed = 32
Config.Coils["SuperSpeedCoil"].WalkSpeed = 50
Config.Coils["MegaSpeedCoil"].WalkSpeed = 75

-- Trail milestone (unlock di summit ke-N)
Config.TrailColors = {
    [1] = White,   -- Unlock di summit pertama
    [5] = Green,   -- Unlock di summit ke-5
    [10] = Gold,   -- Unlock di summit ke-10
    [25] = Pink,   -- Unlock di summit ke-25
    [50] = Purple, -- Unlock di summit ke-50
}
```

## 🎮 Cara Main (Player Experience)

1. **Start** → Spawn di base gunung
2. **Climb** → Naiki gunung, lewati checkpoint (save progress)
3. **Coils** → Ambil speed coil untuk lari lebih cepat
4. **Summit** → Sentuh puncak = dapat coins + summit count
5. **Rebirth** → Klik tombol rebirth untuk permanent speed bonus (reset summit count)
6. **Trail** → Otomatis unlock trail berdasarkan total summit
7. **Leaderboard** → Lihat ranking global di board fisik

## 📊 Data yang Disimpan

| Field | Deskripsi |
|-------|-----------|
| `Summits` | Summit count (reset saat rebirth) |
| `TotalSummits` | Total summit sepanjang waktu |
| `Coins` | Koin yang dikumpulkan |
| `CurrentStage` | Checkpoint terakhir |
| `Rebirths` | Jumlah rebirth |
| `BestTime` | Waktu tercepat summit (detik) |
| `PlayTime` | Total waktu bermain |

## 🔧 Tips & Troubleshooting

- **DataStore tidak bekerja di Studio?** → Aktifkan "Enable Studio Access to API Services" di Game Settings > Security
- **Checkpoint tidak terdeteksi?** → Pastikan naming format benar (`Checkpoint_1`, bukan `Checkpoint 1`)
- **Coil tidak muncul?** → Pastikan nama part sesuai dengan key di `Config.Coils`
- **Leaderboard kosong?** → Tunggu refresh (default 30 detik) atau cek DataStore access

## 📜 Kompatibilitas

- Roblox Studio 2024+
- Menggunakan Rojo-compatible structure (bisa di-sync dengan Rojo)
- Lua 5.1 (Luau)

## 📄 License

Free to use. Credit appreciated! 🙏
