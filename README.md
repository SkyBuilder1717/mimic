# Mimic

Adds fake mimic chest which can spawn randomly in dungeons. Drops wood, diamonds and gold. Can get back to fake form when nobody is near.
**Requires Luanti 5.17.0+**

## API

`mimic.register_mimic(name, def)`:
 - `name`: your name for the mimic
 - `def`:
    - `health`: health of the mimic *(default: `20`)*
    - `armor`: armor of the mimic *(default: `100`)*
    - `damage`: how much damage mimic does *(default: `4`)*
    - `reach`: distance when mimic can damage *(default: `2`)*
    - `view_range`: view sight of the mimic *(default: `16`)*
    - `walk_velocity`: velocity when wondering *(default: `1.5`)*
    - `run_velocity`: velocity when mimic chases a player *(default: `5.5`)*
    - `drops`: what will mimic drop on death *(default: `none`)*
    - `textures`:
        - `top` *(default: `default_chest_top.png`)*
        - `side` *(default: `default_chest_side.png`)*
        - `front` *(default: `default_chest_front.png`)*

### Example:
```lua
mimic.register_mimic("mimic:furnace", {
    health = 40,
    armor = 150,
    damage = 5,
    reach = 4,
    view_range = 24,
    walk_velocity = 2,
    run_velocity = 6,
    drops = {
        {name = "default:cobble", chance = 1, min = 2, max = 4},
        {name = "default:coallump", chance = 2, min = 1, max = 2}
    },
    textures = {
        top = "default_furnace_top.png",
        side = "default_furnace_side.png",
        front = "default_furnace_front.png"
    }
})
```

## License

### SkyBuilder1717:

- `mimic_blank.png` **(CC0)**
- `mimic_chest_spawn.png` **(CC BY-SA 3.0)**
- `init.lua` **(MIT)**

### BlockMen (CC BY-SA 3.0):

- `default_chest_top.png`
- `default_chest_side.png`
- `default_chest_front.png`

*(Original textures used in `mimic_chest_spawn.png` and embed `mimic_*.bbmodel`)*

Source: https://github.com/luanti-org/minetest_game