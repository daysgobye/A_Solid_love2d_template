# Game template


❤️ [LÖVE](https://love2d.org/) template to make 2D games in [Lua](https://www.lua.org/). 
Gosh I just really wanted a quick starting point for simple love 2d projects.

This template will get you up and running with a mvp structure and libs.

Speaking of libs what do I think mvp is? Well this:

* [anim8](https://github.com/kikito/anim8) to make sprites not dumb
* [breezefield](https://github.com/HDictus/breezefield) for simple physics
* [scenery](https://github.com/paltze/scenery) for simple code management 

From here you can add on a [esc](https://github.com/bakpakin/tiny-ecs) and or [tiled support](https://github.com/karai17/Simple-Tiled-Implementation) to look for more libs check the [awesome repo](https://github.com/love2d-community/awesome-love2d).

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

## License

[MIT](LICENSE)
