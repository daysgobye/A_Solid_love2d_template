# Game template


❤️ [LÖVE](https://love2d.org/) template to make 2D games in [Lua](https://www.lua.org/). 
Gosh I just really wanted a quick starting point for simple love 2d projects.

This template will get you up and running with a mvp structure and libs.

Speaking of libs what do I think mvp is? Well this:

* [anim8](https://github.com/kikito/anim8) to make sprites not dumb
* [breezefield](https://github.com/HDictus/breezefield) for simple physics
* [scenery](https://github.com/paltze/scenery) for simple code management 

From here you can add on a [esc](https://github.com/bakpakin/tiny-ecs) and or [tiled support](https://github.com/karai17/Simple-Tiled-Implementation) to look for more libs check the [awesome repo](https://github.com/love2d-community/awesome-love2d).
## Sample Code

`Psa Im no lua/love expert this is just what I learned after my first game. That being said here is how I do things`

* scenery: You can checkout [menu.lua](./views/menu.lua) and [main.lua](./main.lua) for an example of how to make a new view and how to move between views.
* breezefield: I would look at [game.lua](./views/game.lua) and [map.lua](./utils/map.lua) this will show you how to make shapes and init a world and do a custom call back.
* color: you can look at [color.lua](./utils/color.lua) to see how to use hex colors in love 2d also a simple theme systeme.

## Prerequisites

Install [LÖVE](http://love2d.org/#download): .... because your making a love game
Install [Node.js](https://nodejs.org/): just for web builds
## Install

Clone repository:

```sh
git clone ssh://git@codeberg.org/663318/A_solid_love_2d_template.git
cd A_solid_love_2d_template
```

Initialize and update submodules:

```sh
git submodule update --init --recursive
```


## Run

Run game:

```sh
love .
```

## Build

[Build](https://love2d.org/wiki/Game_Distribution) game:
build script will build a `**.love` file and make a web build for you using [love.js](https://www.npmjs.com/package/love.js)
after you have a `**.love` file you can pack that into a exe.

```sh
bash ./build.sh
```

Test web build by running a web server:
```sh
python3 -m http.server -d web
```

View game:

```sh
open http://localhost:8000/
```

## First game from this template
[electron dash](https://daysgobye.itch.io/electron-dash)
## License

[MIT](LICENSE)
