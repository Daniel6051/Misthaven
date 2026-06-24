# ✦ MISTHAVEN – Guía de Instalación

**Alumno:** Daniel Celedón | Legajo 114422  
**Motor:** Godot Engine 4.x  
**Versión:** 0.1 Alpha

---

## 📦 Contenido del proyecto

```
misthaven/
├── project.godot          ← Archivo principal de Godot
├── scenes/
│   ├── MainMenu.tscn      ← Menú principal (pantalla de inicio)
│   ├── Level1.tscn        ← Nivel 1: Aldenveil / El Borde Verde
│   └── Level2.tscn        ← Nivel 2: Llanura Susurrante (jefe final)
├── scripts/
│   ├── GameManager.gd     ← Singleton: inventario, estado, guardado
│   ├── Player.gd          ← Movimiento, salto, ataque, daño
│   ├── Enemy.gd           ← IA base de enemigos (zorro, oso, lobo)
│   ├── Destructible.gd    ← Árboles y rocas que se rompen
│   ├── PlayerVisuals.gd   ← Sprites placeholder generados en runtime
│   ├── MainMenu.gd        ← Lógica del menú
│   ├── Level1.gd          ← Controlador del nivel 1
│   ├── Level2.gd          ← Controlador del nivel 2 + pantalla final
│   └── HUD.gd             ← Corazones, inventario, hints
└── assets/
    └── sprites/           ← (vacío – listo para tus pixel arts)
```

---

## 🚀 Cómo abrir en Godot

1. Descargá **Godot Engine 4.2** o superior desde [godotengine.org](https://godotengine.org)
2. Abrí Godot → **Import** → seleccioná la carpeta `misthaven/`
3. Godot detecta `project.godot` automáticamente
4. Presioná **▶ Play** (F5) para correr desde el menú principal

---

## 🎮 Controles

| Acción       | Tecla                  |
|-------------|------------------------|
| Mover       | A / D  o  ← →         |
| Saltar      | ESPACIO, W, ↑          |
| Correr      | SHIFT (mantener)       |
| Atacar      | Z  o  Click izquierdo  |

---

## ⚔️ Enemigos

| Enemigo    | Nivel | Vida | Velocidad | Daño | Drop        |
|-----------|-------|------|-----------|------|-------------|
| Zorro     | 1     | 2    | Rápido    | 1    | 1 Madera    |
| Lobo      | 1-2   | 3-4  | Muy rápido| 1    | 1 Piedra    |
| Oso       | 1-2   | 5-6  | Lento     | 2    | 2-3 Madera  |
| **Oso Jefe** | 2  | 12   | Lento     | 3    | 3 Cristales |

---

## 📋 Estado actual (v0.1 Alpha)

### ✅ Implementado
- Menú principal con fade in/out
- Movimiento plataformer (caminar, correr, saltar con coyote time)
- Sistema de ataque con hitbox y knockback
- IA de enemigos: patrulla → persecución → ataque
- Daño bidireccional (jugador daña enemigos y viceversa)
- HUD: corazones, inventario, hints
- 5 enemigos en Nivel 1, 6 en Nivel 2 (incluyendo jefe)
- Transición de nivel con fade
- Guardado simple en JSON
- Pantalla de victoria al completar Nivel 2
- Objetos destructibles (Destructible.gd listo para usar)
- GameManager como singleton para estado global

### 🔲 Próximos pasos sugeridos
- Agregar sprites pixel art en `assets/sprites/`
- Crear `AnimatedSprite2D` con SpriteFrames reales para Kai y enemigos
- Agregar árboles y rocas destructibles en los niveles
- Música y efectos de sonido
- TileMap para el suelo y plataformas con tiles reales
- Bruma visual con shader o GPUParticles2D

---

## 💡 Nota sobre los sprites

Los enemigos y el jugador usan **rectángulos de colores placeholder** generados por código
para que el proyecto funcione inmediatamente sin assets externos.

Para agregar sprites reales:
1. Creá tus sprites en **Aseprite** y exportalos como PNG
2. Copiá los archivos a `assets/sprites/`
3. En la escena del jugador, agregá un `AnimatedSprite2D` con los frames correspondientes
4. El `Player.gd` ya llama `sprite.play("idle")`, `sprite.play("walk")`, etc.

---

*MISTHAVEN – Daniel Celedón – Universidad del Aconcagua – 2026*
