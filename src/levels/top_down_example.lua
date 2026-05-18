return {
  version = "1.10",
  luaversion = "5.1",
  tiledversion = "1.12.1",
  class = "",
  orientation = "orthogonal",
  renderorder = "right-down",
  width = 30,
  height = 20,
  tilewidth = 16,
  tileheight = 16,
  nextlayerid = 6,
  nextobjectid = 15,
  properties = {},
  tilesets = {
    {
      name = "floor",
      firstgid = 1,
      class = "",
      tilewidth = 16,
      tileheight = 16,
      spacing = 0,
      margin = 0,
      columns = 7,
      image = "../assets/sprites/atlas_floor-16x16.png",
      imagewidth = 112,
      imageheight = 112,
      objectalignment = "unspecified",
      tilerendersize = "tile",
      fillmode = "stretch",
      tileoffset = {
        x = 0,
        y = 0
      },
      grid = {
        orientation = "orthogonal",
        width = 16,
        height = 16
      },
      properties = {},
      wangsets = {},
      tilecount = 49,
      tiles = {}
    },
    {
      name = "walls",
      firstgid = 50,
      class = "",
      tilewidth = 16,
      tileheight = 16,
      spacing = 0,
      margin = 0,
      columns = 12,
      image = "../assets/sprites/atlas_walls-16x16.png",
      imagewidth = 192,
      imageheight = 64,
      objectalignment = "unspecified",
      tilerendersize = "tile",
      fillmode = "stretch",
      tileoffset = {
        x = 0,
        y = 0
      },
      grid = {
        orientation = "orthogonal",
        width = 16,
        height = 16
      },
      properties = {},
      wangsets = {},
      tilecount = 48,
      tiles = {}
    }
  },
  layers = {
    {
      type = "tilelayer",
      x = 0,
      y = 0,
      width = 30,
      height = 20,
      id = 1,
      name = "floor",
      class = "",
      visible = true,
      opacity = 1,
      offsetx = 0,
      offsety = 0,
      parallaxx = 1,
      parallaxy = 1,
      properties = {},
      encoding = "lua",
      chunks = {
        {
          x = 0, y = 0, width = 16, height = 16,
          data = {
            19, 8, 3, 2, 16, 16, 10, 16, 8, 16, 1, 2, 2, 9, 2, 20,
            26, 15, 8, 1, 16, 9, 10, 3, 15, 16, 9, 2, 2, 2, 9, 27,
            26, 1, 10, 15, 9, 1, 3, 9, 16, 2, 3, 2, 9, 1, 1, 27,
            26, 10, 9, 8, 1, 9, 9, 1, 15, 3, 2, 16, 3, 15, 8, 27,
            26, 15, 3, 8, 9, 3, 9, 1, 16, 9, 3, 16, 8, 1, 2, 27,
            26, 3, 9, 10, 15, 9, 16, 10, 3, 8, 10, 1, 16, 10, 10, 27,
            26, 3, 2, 16, 15, 3, 15, 10, 15, 1, 9, 8, 2, 15, 1, 27,
            26, 3, 1, 10, 8, 2, 1, 3, 8, 10, 2, 16, 16, 10, 3, 27,
            26, 1, 3, 2, 9, 1, 10, 15, 15, 15, 2, 9, 8, 1, 3, 27,
            26, 16, 3, 1, 2, 3, 3, 8, 3, 1, 10, 9, 8, 2, 16, 27,
            26, 15, 9, 1, 8, 15, 8, 2, 1, 8, 8, 8, 16, 16, 3, 27,
            26, 9, 3, 8, 16, 3, 3, 16, 9, 3, 9, 8, 15, 1, 10, 27,
            26, 15, 8, 3, 8, 1, 1, 15, 15, 16, 9, 9, 9, 15, 10, 27,
            26, 9, 3, 3, 3, 1, 2, 10, 3, 1, 15, 8, 1, 16, 3, 27,
            26, 10, 8, 8, 1, 10, 8, 9, 8, 10, 9, 9, 15, 2, 8, 27,
            33, 9, 16, 2, 10, 10, 8, 2, 1, 16, 9, 9, 9, 10, 1, 34
          }
        }
      }
    },
    {
      type = "tilelayer",
      x = 0,
      y = 0,
      width = 30,
      height = 20,
      id = 2,
      name = "walls",
      class = "col",
      visible = true,
      opacity = 1,
      offsetx = 0,
      offsety = 0,
      parallaxx = 1,
      parallaxy = 1,
      properties = {},
      encoding = "lua",
      chunks = {
        {
          x = 0, y = 0, width = 16, height = 16,
          data = {
            51, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 53,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            63, 88, 88, 88, 88, 88, 53, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 74, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 62, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            63, 88, 88, 88, 88, 88, 77, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            62, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 62,
            75, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 88, 77
          }
        }
      }
    },
    {
      type = "objectgroup",
      draworder = "topdown",
      id = 4,
      name = "Object Layer 1",
      class = "",
      visible = true,
      opacity = 1,
      offsetx = 0,
      offsety = 0,
      parallaxx = 1,
      parallaxy = 1,
      properties = {},
      objects = {
        {
          id = 3,
          name = "Player",
          type = "",
          shape = "point",
          x = 35,
          y = 217.5,
          width = 0,
          height = 0,
          rotation = 0,
          opacity = 1,
          visible = true,
          properties = {}
        }
      }
    }
  }
}
