# Just Draw It

An immediate-mode UI library for Roblox.

I have forever deeply hated the design of declarative UI libraries, the UI state
functions having to expand into gameplay code along with the messy and confusing
state behaviour for beginners. Just Draw It does the opposite. You write your UI as
a normal function that runs every frame, right next to your gameplay code. The
library runs that function each frame and reconciles the result against what's
already on screen, like a virtual DOM, only touching what actually changed.

There's no state to declare and no bindings to wire up. To change the UI you change
the values your draw function reads.

```luau
local jdi = require(ReplicatedStorage.JustDrawIt)
local e, dom, mount = jdi.create, jdi.dom, jdi.mount

local clicks = 0

local function draw()
    return e "ScreenGui" {
        e "TextButton" {
            Size = UDim2.fromOffset(200, 50),
            Text = `clicked {clicks} times`,
            Activated = function()
                clicks += 1
            end,
        },
    }
end

mount( dom(draw), playerGui )
```

`draw` runs every frame. When `clicks` changes the button's `Text` updates; nothing
else is rewritten.

## The three functions

### create (`e`)

```luau
local e = jdi.create
```

`e "ClassName" { ...props... }` returns a description of an element, not a real
`Instance`. The dom is what turns those descriptions into Instances and keeps them
up to date.

The properties table holds three kinds of thing:

```luau
e "TextLabel" {
    -- string keys are Roblox properties
    Text = "Hi!",
    TextColor3 = Color3.new(1, 1, 1),

    -- a function on an event property is a listener
    InputBegan = function(input)
        print(input.UserInputType)
    end,

    -- the array part is children, given directly...
    e "Frame" {},

    -- ...or returned from a function
    function()
        return {
            e "Frame" {},
            e "Frame" {},
        }
    end,
}
```

Call `e` outside of a draw and it errors, since a loose element has nothing to
attach to.

The property table is typed against the class you pass, so `e "TextLabel" { ... }`
knows about `Text`, `RichText`, `TextColor3` and so on, and complains if you set
something a `TextLabel` doesn't have.

### dom

```luau
local d = dom(draw)
```

`dom` takes your draw function and holds the reconciliation state for the tree it
returns. It's the part that remembers what was drawn last frame so it can work out
the difference. Usually you pass it straight into `mount`.

### mount

```luau
local cleanup = mount( dom(draw), targetInstance )
```

`mount` draws once, then redraws on every `Heartbeat`, parenting the result under
`targetInstance`. It hands back a function that stops the loop and destroys
everything the dom made:

```luau
local cleanup = mount( dom(draw), playerGui )

-- later
cleanup()
```

## What happens each frame

You never push updates. The draw function reads whatever the current values are and
the dom sorts out the rest.

Properties get compared against the last value that was written, so only real
changes hit the Instance. Re-running the whole draw every frame stays cheap.

Events need a little care. A function on a signal property (`Activated`,
`InputBegan`, ...) keeps one connection alive for the life of the element. Your draw
makes a new closure for the listener every frame, but the connection always calls
the most recent one, so nothing reconnects and the handler always sees current
state.

A function on a property that *isn't* a signal is run each frame to produce the
value:

```luau
e "TextLabel" {
    BackgroundColor3 = function()
        return if selected then GREEN else GREY
    end,
}
```

This is only a convenience. Writing the value inline does the same thing, since the
draw already runs every frame.

One gotcha: a property you stop passing keeps whatever value it had last, because
there's nothing to reset it to. If a property has more than one possible value,
always pass it.

## Children and lists

The array part of the table is the element's children, in order. They're matched
across frames so the Instances get reused instead of rebuilt.

Matching is by position and class by default. That falls apart for lists that grow,
shrink or reorder, so tag each item with `key` and its Instance follows the item
around instead of being thrown away when positions shift:

```luau
local key = jdi.key

local function draw()
    return e "Frame" {
        e "UIListLayout" {},

        function()
            local items = {}
            for i, todo in todos do
                items[i] = e "TextLabel" {
                    key(todo.id),
                    Text = todo.label,
                }
            end
            return items
        end,
    }
end
```

Drop an item from `todos` and its key goes with it, so that Instance is destroyed.
Add one and a new Instance appears. The rest stay put.

## Components

A component is a function that returns an element. Call it from your draw or from
another component:

```luau
local function Button(label: string, onClick: () -> ())
    return e "TextButton" {
        Size = UDim2.fromOffset(160, 40),
        Text = label,
        Activated = onClick,
    }
end

local function draw()
    return e "ScreenGui" {
        e "Frame" {
            e "UIListLayout" { Padding = UDim.new(0, 8) },
            Button("Save", save),
            Button("Cancel", cancel),
        },
    }
end
```

## Reference

- `jdi.create` / `e`: `e "Class" { props }` describes an element. Has to run inside a draw.
- `jdi.dom`: `dom(draw)` wraps a draw function into a virtual DOM.
- `jdi.mount`: `mount(dom, target)` draws into `target` every frame and returns a teardown function.
- `jdi.key`: `key(value)` gives a child a stable identity. Goes in the array part.

Exported types: `jdi.VNode` (what `create` returns) and `jdi.Dom` (what `dom`
returns).

## Layout

```
src/
  init.luau     public API
  Create.luau   element descriptors and the typed e()
  Dom.luau      the reconciler
  Mount.luau    the redraw loop
  Runtime.luau  the "inside a dom" guard
dev/
  init.client.luau  a runnable demo for Studio
```

`dev/init.client.luau` mounts a demo panel into your `PlayerGui` covering per-frame
properties, events, derived values and a keyed list. Sync with Rojo and hit Play.
