rm -rf web
rm web.zip


zip -9 -r game.love .

npx love.js game.love web -c

