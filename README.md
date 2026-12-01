# vanta-smallresources

Small gameplay features for [Vanta Core](https://github.com/Vanta-Core-FiveM/vanta-core), in one resource. Forked from qb-smallresources.

- Food, drinks, alcohol and drugs, with their effects
- Body armour, parachutes, fireworks, binoculars, lockpicks (item use)
- Crash ejection and a race harness (the seatbelt key itself is vanta-hud's)
- Carwashes, teleport pads (elevators), pushing broken-down vehicles
- AFK kick, hands up, crouch, point, tackle, no seat shuffling, `/id`
- No ambient cops, dispatch, wanted levels, weapon drops or blacklisted vehicles; traffic and ped density
- Discord or FiveManage logging, Discord rich presence, daily timed jobs

## Requirements

- [vanta-core](https://github.com/Vanta-Core-FiveM/vanta-core)
- An inventory: [vanta-inventory](https://github.com/Vanta-Core-FiveM/vanta-inventory) (or qb-inventory)

### Optional

- [vanta-hud](https://github.com/Vanta-Core-FiveM/vanta-hud): seatbelt, cruise control, stress relief from food and joints
- [vanta-target](https://github.com/Vanta-Core-FiveM/vanta-target): pushing vehicles, carwashes and teleport pads (elevators, doors). Without it, or with `setr UseTarget false`, carwashes and pads use [E] prompts
- progressbar: used for the progress bars when it's running. Without it, a built-in one shows the time left
  in the corner (X cancels)

PolyZone and qb-menu are not needed.

## Installation

Put this folder in your `resources` directory and add, after `vanta-core`:

```cfg
ensure vanta-smallresources
```

Settings are in `config.lua`. Discord webhooks are at the top of `server/logs.lua`.

The resource also answers to the `qb-smallresources` name, so `exports['qb-smallresources']` calls from other
resources still work.

## How item use works

Using an item plays a progress bar. The server starts the use, and when the bar finishes it checks the use was
started and lasted long enough, takes the item and applies the effect itself. Clients never send hunger,
thirst or armour values. Cancelling the bar keeps the item.

Food and drink amounts in `Config.Consumables` are `{ min, max }` ranges, rolled on every use.

## For other resources

```lua
-- add a consumable (replenish: a number or { min, max })
exports['vanta-smallresources']:AddFood('burger', { 30, 40 })
exports['vanta-smallresources']:AddDrink('lemonade', 35)
exports['vanta-smallresources']:AddAlcohol('rum', { 20, 30 })
exports['vanta-smallresources']:AddCustom('energy_bar', { progress = { label = 'Eating...', time = 3000 }, replenish = { type = 'Hunger', replenish = 20 } })

-- change needs from server code
exports['vanta-smallresources']:AddHunger(source, 25)
exports['vanta-smallresources']:AddThirst(source, 25)

-- logs (server only)
exports['vanta-smallresources']:CreateLog('default', 'Title', 'green', 'Message')
TriggerEvent('qb-log:server:CreateLog', 'default', 'Title', 'green', 'Message') -- the old way still works

-- daily jobs (server)
local id = exports['vanta-smallresources']:CreateTimedJob(6, 0, function(day, hour, min) end)
exports['vanta-smallresources']:StopTimedJob(id)
```

Client exports: `HasHarness`, `HasSeatbeltOn`, `getHandsup`, `GetAlcoholCount`, `addDisableControls`,
`removeDisableControls`, `addDisableHudComponents`, `removeDisableHudComponents`, `setDisplayAmmo`, `DecorSet`.

### Changes from qb-smallresources

These events were removed because any client could use them to cheat: `consumables:server:addHunger`,
`consumables:server:addThirst` (set your own hunger and thirst), `consumables:server:AddParachute` and
`consumables:server:resetArmor` (free items), `equip:harness` and `seatbelt:DoHarnessDamage` (edit any item),
`tackle:server:TacklePlayer` (knock down anyone on the server). `qb-log:server:CreateLog` is now server-side
only: clients could post to your log channels and ping @everyone. Server code should use the exports above.

## Testing

```sh
lua tools/test_server.lua
```

Runs the server code against fake natives and checks the item flow, the removed exploits, the harness,
tackle, carwash and timed jobs.

## Credits

Based on qb-smallresources by the QBCore Framework team and contributors; their history is kept in this repository's git log.

## License

    vanta-smallresources
    Copyright (C) 2026 Vanta Core contributors

    Based on qb-smallresources, QBCore Framework
    Copyright (C) 2021 Joshua Eger

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>
