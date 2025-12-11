# Game template

[![build](https://github.com/remarkablegames/two_btns/actions/workflows/build.yml/badge.svg)](https://github.com/remarkablegames/two_btns/actions/workflows/build.yml)

❤️ [LÖVE](https://love2d.org/) template to make 2D games in [Lua](https://www.lua.org/). 
## Prerequisites

Install [LÖVE](http://love2d.org/#download):

```sh
brew install love
```

Install [Node.js](https://nodejs.org/):

```sh
brew install node
```

## Install

Clone repository:

```sh
git clone https://github.com/remarkablegames/game.git
cd game
```

Initialize and update submodules:

```sh
git submodule update --init --recursive
```

Rename game:

```sh
git grep -l game | xargs sed -i '' -e 's/two_btns/my-game/g'
git grep -l 'Game' | xargs sed -i '' -e 's/Two Btns/My Game/g'
```

## Run

Run game:

```sh
love .
```

## Build

[Build](https://love2d.org/wiki/Game_Distribution) game:

```sh
bash ./build.sh
```

Open game:

```sh
open two_btns.love
```

## Web

Build for web using [love.js](https://www.npmjs.com/package/love.js):


Run web server:

```sh
python3 -m http.server -d web
```

View game:

```sh
open http://localhost:8000/
```

## License

[MIT](LICENSE)
