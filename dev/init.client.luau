-- Demo for poking at the library in Studio. Runs on the client and mounts a panel
-- into PlayerGui. Change the values the draw reads and the panel follows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local jdi = require(ReplicatedStorage:WaitForChild("JustDrawIt"))
local e = jdi.create
local dom = jdi.dom
local mount = jdi.mount
local key = jdi.key

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- state the draw reads each frame
local clicks = 0

-- cycles 1..4 so we can watch the list grow and shrink
local function listCount()
    return 1 + math.floor(os.clock() % 4)
end

local function listItem(index: number)
    return e "TextLabel" {
        key("item-" .. index), -- stable identity so reordering keeps the Instance
        Name = "Item" .. index,
        Size = UDim2.fromOffset(180, 28),
        BackgroundColor3 = Color3.fromHSV((index * 0.13) % 1, 0.5, 0.9),
        TextColor3 = Color3.new(0, 0, 0),
        Text = "list item #" .. index,
        TextSize = 16,
    }
end

local function draw()
    return e "ScreenGui" {
        Name = "JustDrawItDemo",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,

        e "Frame" {
            Name = "Panel",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(220, 360),
            BackgroundColor3 = Color3.fromRGB(30, 30, 35),

            e "UIListLayout" {
                Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                SortOrder = Enum.SortOrder.LayoutOrder,
            },
            e "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
            },

            -- Text changes every frame; the dom only writes it when it differs
            e "TextLabel" {
                Size = UDim2.fromOffset(196, 28),
                BackgroundColor3 = Color3.fromRGB(45, 45, 55),
                TextColor3 = Color3.new(1, 1, 1),
                TextSize = 16,
                Text = string.format("clock: %.1f", os.clock()),
            },

            -- Activated rebuilds every frame but the connection survives, so this
            -- doesn't leak connections
            e "TextButton" {
                Size = UDim2.fromOffset(196, 32),
                BackgroundColor3 = Color3.fromRGB(70, 110, 70),
                TextColor3 = Color3.new(1, 1, 1),
                TextSize = 16,
                Text = "clicks: " .. clicks,
                Activated = function()
                    clicks += 1
                    print("clicked", clicks)
                end,
            },

            -- a function on a non-event property is run for its value each frame
            e "TextLabel" {
                Size = UDim2.fromOffset(196, 28),
                TextColor3 = Color3.new(1, 1, 1),
                TextSize = 16,
                BackgroundColor3 = function()
                    return if clicks % 2 == 0
                        then Color3.fromRGB(55, 55, 75)
                        else Color3.fromRGB(75, 55, 55)
                end,
                Text = "parity tints via fn",
            },

            -- the list count cycles, so items come and go without rebuilding the rest
            function()
                local items = {}
                for i = 1, listCount() do
                    items[i] = listItem(i)
                end
                return items
            end,
        },
    }
end

local cleanup = mount(dom(draw), playerGui)

-- clean up on hot-reload / script removal
script.Destroying:Connect(cleanup)

print("[JustDrawIt] demo mounted")
