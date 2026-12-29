-- Lienzo: las ventanas quedan sueltas en un espacio sin bordes por el que se
-- mueve la vista con el mouse. Es el modo normal; Super + G cambia al mosaico y
-- de vuelta (se recuerda en ~/.local/state/draqos/ventanas).
--
-- Mover la vista es mover todas las ventanas del espacio de trabajo a la vez, sin
-- plugins. Cada espacio de trabajo es un lienzo aparte. Alejarse para ver todo lo
-- hace Quickshell (quickshell/.../lienzo/Lienzo.qml).

local M = {}

-- Ajustes
local GAP          = 28     -- hueco minimo entre ventanas al colocarlas
local MAX_W, MAX_H = 0.60, 0.74   -- tamano maximo de una ventana nueva, en partes de la pantalla
local MIN_W, MIN_H = 0.44, 0.50   -- y minimo, para las que se abren muy pequenas
local STEP         = 80     -- Super + Shift + flechas, en pixeles
local SWIPE        = 1.6    -- velocidad de los tres dedos
local FRICTION     = 0.93   -- impulso al soltar: 0 se para en seco, cerca de 1 sigue mas
local TICK         = 7      -- ms entre pasos mientras se arrastra (144 Hz)
local TAG          = "lienzo"

-- Ventanas de ayuda: se quedan en el centro de la vista
local HELPERS = { "xdg%-desktop%-portal", "polkit", "pinentry", "hyprland%-run", "hyprland%-dialog" }

local stateDir  = (os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state")) .. "/draqos"
local stateFile = stateDir .. "/ventanas"

local function readMode()
    local file = io.open(stateFile, "r")
    if not file then return "lienzo" end
    local text = file:read("*l")
    file:close()
    return text == "mosaico" and "mosaico" or "lienzo"
end
M.active = readMode() == "lienzo"

----------------
-- Utilidades --
----------------

local function run(dispatcher) return hl.dispatch(dispatcher) end

local function round(n) return math.floor(n + 0.5) end

-- Zona visible sin la barra ni el dock
local function viewOf(monitor)
    local r = monitor.reserved
    local w, h = monitor.width / monitor.scale, monitor.height / monitor.scale
    if monitor.transform % 2 == 1 then w, h = h, w end
    return { x = monitor.x + r.left, y = monitor.y + r.top, w = w - r.left - r.right, h = h - r.top - r.bottom }
end

local function boxOf(window)
    local at, size = window.at, window.size
    return { x = at.x, y = at.y, w = size.x, h = size.y }
end

local function contains(box, x, y)
    return x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h
end

local function inside(box, view)
    return box.x >= view.x and box.y >= view.y and box.x + box.w <= view.x + view.w and box.y + box.h <= view.y + view.h
end

-- Parte de la ventana que se ve, de 0 a 1
local function visiblePart(box, view)
    local w = math.min(box.x + box.w, view.x + view.w) - math.max(box.x, view.x)
    local h = math.min(box.y + box.h, view.y + view.h) - math.max(box.y, view.y)
    if w <= 0 or h <= 0 then return 0 end
    return w * h / math.max(1, box.w * box.h)
end

-- Ventanas que se mueven con la vista
local function canvasWindows(workspace)
    local list = {}
    if not workspace then return list end
    for _, w in ipairs(hl.get_workspace_windows(workspace) or {}) do
        if w.mapped and w.floating and not w.pinned and (w.fullscreen or 0) == 0 then list[#list + 1] = w end
    end
    return list
end

local function visibleWorkspace(monitor)
    return monitor and (monitor.active_special_workspace or monitor.active_workspace)
end

-- El mouse esta sobre el fondo: ni ventana ni barra, dock o panel
local function overEmpty()
    local pos, monitor = hl.get_cursor_pos(), hl.get_monitor_at_cursor()
    if not pos or not monitor then return false end
    for _, layer in ipairs(hl.get_layers({ monitor = monitor }) or {}) do
        if layer.mapped and layer.layer >= 2 and contains(layer, pos.x, pos.y) then return false end
    end
    local workspace = visibleWorkspace(monitor)
    if not workspace or workspace.has_fullscreen then return false end
    for _, w in ipairs(hl.get_workspace_windows(workspace) or {}) do
        if w.mapped and not w.hidden and contains(boxOf(w), pos.x, pos.y) then return false end
    end
    for _, w in ipairs(hl.get_windows({ floating = true }) or {}) do
        if w.pinned and contains(boxOf(w), pos.x, pos.y) then return false end
    end
    return true
end

--------------------
-- Mover la vista --
--------------------

local stillRule   -- regla que quita la animacion mientras se arrastra
local pan         -- arrastre en curso
local peeking     -- ventanas asomadas por M.peek, con su sitio

-- Lo que se mueva ahora llega de golpe, sin animacion. La regla se quita un poco
-- despues: Hyprland la mira en cada fotograma, no al mover
local stillTurn = 0
local function still()
    stillTurn = stillTurn + 1
    local turn = stillTurn
    stillRule:set_enabled(true)
    hl.timer(function()
        if turn == stillTurn and not peeking and not (pan and pan.moving) then stillRule:set_enabled(false) end
    end, { timeout = 60, type = "oneshot" })
end

local function shift(windows, dx, dy)
    if dx == 0 and dy == 0 then return end
    for _, w in ipairs(windows) do
        run(hl.dsp.window.move({ x = dx, y = dy, relative = true, window = w }))
    end
end

local function endPeek()
    if not peeking then return end
    still()
    for _, p in ipairs(peeking) do
        if p.window.mapped then run(hl.dsp.window.move({ x = p.x, y = p.y, window = p.window })) end
    end
    peeking = nil
end

local spots = {}   -- sitio en el lienzo de cada ventana maximizada, por direccion

local function maximize(window)
    spots[window.address] = boxOf(window)
    run(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = window }))
end

-- Devuelve la ventana maximizada a su tamano y su sitio en el lienzo
local function restore(workspace, except)
    if not workspace or not workspace.has_fullscreen then return end
    local window = workspace.fullscreen_window
    if window and window ~= except and window.fullscreen == 1 then
        run(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = window }))
    end
end

local function endPan()
    endPeek()
    if not pan then return end
    if pan.timer then pan.timer:set_enabled(false) end
    local moving = pan.moving
    pan = nil
    if moving then still() end
end

-- Mueve la vista con decimales: lo que no llega a un pixel queda para el proximo paso
local function panBy(dx, dy)
    pan.restX, pan.restY = pan.restX + dx, pan.restY + dy
    local ix, iy = round(pan.restX), round(pan.restY)
    pan.restX, pan.restY = pan.restX - ix, pan.restY - iy
    if not pan.moving then
        pan.moving = true
        stillRule:set_enabled(true)
    end
    shift(pan.windows, ix, iy)
end

local function newPan()
    endPan()
    local monitor = hl.get_monitor_at_cursor() or hl.get_active_monitor()
    local workspace = visibleWorkspace(monitor)
    restore(workspace)
    if not workspace or workspace.has_fullscreen then return false end
    pan = { windows = canvasWindows(workspace), restX = 0, restY = 0, vx = 0, vy = 0 }
    return true
end

-- Tras soltar, la vista sigue un poco y se frena
local function coast()
    pan.vx, pan.vy = pan.vx * FRICTION, pan.vy * FRICTION
    if math.abs(pan.vx) < 0.4 and math.abs(pan.vy) < 0.4 then endPan() return end
    panBy(pan.vx, pan.vy)
end

local function tick()
    if not pan then return end
    -- una ventana cerrada durante el arrastre invalida la lista
    if pan.stale then
        pan.windows = canvasWindows(visibleWorkspace(hl.get_monitor_at_cursor()))
        pan.stale = false
    end
    if pan.released then coast() return end
    local pos = hl.get_cursor_pos()
    if not pos then return end
    local dx, dy = pos.x - pan.x, pos.y - pan.y
    -- Un clic con un temblor no mueve nada
    if not pan.moving and math.abs(dx) < 4 and math.abs(dy) < 4 then return end
    pan.x, pan.y = pos.x, pos.y
    pan.vx, pan.vy = pan.vx * 0.7 + dx * 0.3, pan.vy * 0.7 + dy * 0.3
    if dx ~= 0 or dy ~= 0 then panBy(dx, dy) end
end

local function startDrag()
    local pos = hl.get_cursor_pos()
    if not pos or not newPan() then return end
    pan.x, pan.y = pos.x, pos.y
    pan.timer = hl.timer(tick, { timeout = TICK, type = "repeat" })
end

local function release()
    if not pan or pan.released or pan.swipe then return end
    if pan.moving then pan.released = true else endPan() end
end

------------------------
-- Colocar y encontrar --
------------------------

-- Lleva la vista a una ventana, con la animacion normal
local function center(window)
    local monitor = window.monitor
    if not monitor or not window.workspace or window.pinned or not window.floating or (window.fullscreen or 0) ~= 0 then return end
    endPan()
    local view, box = viewOf(monitor), boxOf(window)
    shift(canvasWindows(window.workspace),
        round(view.x + (view.w - box.w) / 2 - box.x), round(view.y + (view.h - box.h) / 2 - box.y))
end

-- La vista va a una ventana y la maximiza. La que lo estuviera vuelve a su sitio.
local flying   -- viaje en curso: { target = direccion }
local fly, travellers
local function open(window)
    if not window or not window.workspace then return end
    endPan()
    restore(window.workspace, window)
    if not window.floating or window.pinned or (window.fullscreen or 0) ~= 0 then return end
    center(window)
    maximize(window)
end

-- Hueco libre cerca de la vista y tambien del centro del grupo, para que crezca
-- en todas las direcciones y no en una fila. Primero los que se ven enteros.
local function freeSpot(w, h, taken, view)
    local cx, cy = view.x + view.w / 2, view.y + view.h / 2
    local gx, gy = cx, cy
    if #taken > 0 then
        gx, gy = 0, 0
        for _, b in ipairs(taken) do gx, gy = gx + (b.x + b.w / 2) / #taken, gy + (b.y + b.h / 2) / #taken end
    end
    -- 1.3: una pantalla es mas ancha que alta, y subir o bajar no debe costar mas
    local function far(x, y, tx, ty)
        return math.sqrt(((x + w / 2 - tx) / view.w) ^ 2 + ((y + h / 2 - ty) / (view.h * 1.3)) ^ 2)
    end
    local xs, ys = { cx - w / 2 }, { cy - h / 2 }
    for _, b in ipairs(taken) do
        for _, x in ipairs({ b.x, b.x + (b.w - w) / 2, b.x + b.w - w, b.x - GAP - w, b.x + b.w + GAP }) do xs[#xs + 1] = x end
        for _, y in ipairs({ b.y, b.y + (b.h - h) / 2, b.y + b.h - h, b.y - GAP - h, b.y + b.h + GAP }) do ys[#ys + 1] = y end
    end
    local best, bestCost
    for _, x in ipairs(xs) do
        for _, y in ipairs(ys) do
            local cost = far(x, y, cx, cy) + 1.5 * far(x, y, gx, gy)
            if not inside({ x = x, y = y, w = w, h = h }, view) then cost = cost + 10 end
            if not bestCost or cost < bestCost then
                local free = true
                for _, b in ipairs(taken) do
                    if x < b.x + b.w + GAP and x + w + GAP > b.x and y < b.y + b.h + GAP and y + h + GAP > b.y then
                        free = false
                        break
                    end
                end
                if free then best, bestCost = { x = round(x), y = round(y) }, cost end
            end
        end
    end
    return best or { x = round(cx - w / 2), y = round(cy - h / 2) }
end

local function isHelper(window)
    for _, pattern in ipairs(HELPERS) do
        if window.class:lower():find(pattern) then return true end
    end
    return false
end

-- La ventana del mismo programa usada hace menos
local function ownerOf(window, others)
    local owner
    for _, o in ipairs(others) do
        if o.pid == window.pid and (not owner or o.focus_history_id < owner.focus_history_id) then owner = o end
    end
    return owner
end

local function clampSize(size, view)
    return round(math.max(math.min(size.x, view.w * MAX_W), view.w * MIN_W)),
        round(math.max(math.min(size.y, view.h * MAX_H), view.h * MIN_H))
end

local function place(window, taken, view)
    local w, h = clampSize(window.size, view)
    if w ~= window.size.x or h ~= window.size.y then
        run(hl.dsp.window.resize({ x = w, y = h, window = window }))
        -- el programa puede tener un tamano minimo mayor
        w, h = window.size.x, window.size.y
    end
    local spot = freeSpot(w, h, taken, view)
    run(hl.dsp.window.move({ x = spot.x, y = spot.y, window = window }))
    run(hl.dsp.window.tag({ tag = "+" .. TAG, window = window }))
    return { x = spot.x, y = spot.y, w = w, h = h }
end

local function hasTag(window)
    local tags = window.tags
    if type(tags) == "string" then return tags:find(TAG, 1, true) ~= nil end
    for _, t in ipairs(tags or {}) do
        if t:gsub("%*$", "") == TAG then return true end
    end
    return false
end

local function onOpen(window)
    if pan then pan.stale = true end
    local monitor = window.monitor
    if not monitor or window.pinned or (window.fullscreen or 0) ~= 0 then return end
    -- Un dialogo queda encima de la maximizada; una ventana nueva la devuelve a su sitio
    if not window.floating then restore(window.workspace) end
    local others = {}
    for _, w in ipairs(canvasWindows(window.workspace)) do
        if w ~= window then others[#others + 1] = w end
    end
    if isHelper(window) then
        run(hl.dsp.window.float({ action = "on", window = window }))
        return
    end
    -- Hyprland ya deja flotando los dialogos: van sobre la ventana que los abrio
    local owner = window.floating and ownerOf(window, others)
    if owner then
        local b, s = boxOf(owner), window.size
        run(hl.dsp.window.move({ x = round(b.x + (b.w - s.x) / 2), y = round(b.y + (b.h - s.y) / 2), window = window }))
        return
    end
    if not window.floating then run(hl.dsp.window.float({ action = "on", window = window })) end
    local taken = {}
    for _, w in ipairs(others) do taken[#taken + 1] = boxOf(w) end
    local view = viewOf(monitor)
    if not inside(place(window, taken, view), view) then center(window) end
end

-- Foco pedido desde el dock, el lanzador, Alt + Tab...: si la ventana casi no se
-- ve, la vista va hacia ella. El foco por pasar el mouse no mueve nada.
local REASON = { hover = 1, click = 16, new = 65536 }
local function onActive(window, reason)
    if not window or pan then return end
    if reason & (REASON.hover | REASON.click | REASON.new) ~= 0 then return end
    -- Tras el aviso, para no mover ventanas a mitad del cambio de foco
    hl.timer(function()
        local monitor = window.monitor
        if monitor and not pan and not window.workspace.has_fullscreen and visiblePart(boxOf(window), viewOf(monitor)) <= 0.7 then center(window) end
    end, { timeout = 5, type = "oneshot" })
end

-- Al cerrar la ultima ventana a la vista, va a la que se usaba antes. Se espera
-- un momento a que Hyprland la quite de la lista y elija la siguiente
local function onClose()
    if pan then pan.stale = true end
    hl.timer(function()
        local window = hl.get_active_window()
        if pan or not window or not window.monitor then return end
        local view = viewOf(window.monitor)
        for _, w in ipairs(canvasWindows(window.workspace)) do
            if visiblePart(boxOf(w), view) > 0.3 then return end
        end
        center(window)
    end, { timeout = 80, type = "oneshot" })
end

---------------------------------
-- Viajar (con lienzo/Lienzo.qml) --
---------------------------------

-- Hyprland mueve cada ventana por su cuenta y no puede alejarse. El viaje lo pinta
-- Quickshell: tapa las ventanas con sus miniaturas y mueve una sola camara, y
-- mientras tanto aqui se coloca todo debajo, de golpe.

-- Las que se ven en el viaje: las del lienzo y la maximizada
function travellers(workspace)
    local list = canvasWindows(workspace)
    local full = workspace and workspace.has_fullscreen and workspace.fullscreen_window
    if full and full.fullscreen == 1 and full.floating and not full.pinned then list[#list + 1] = full end
    return list
end

local function tell(text) run(hl.dsp.event("lienzo " .. text)) end

local function isCovered() return #(hl.get_layers({ namespace = "draqos-lienzo" }) or {}) > 0 end

-- Manda a Quickshell donde esta cada ventana y que hacer
local function send(message)
    endPan()
    local monitor = hl.get_active_monitor()
    local workspace = visibleWorkspace(monitor)
    if not workspace then return end
    tell("clear")
    local v = viewOf(monitor)
    tell(string.format("area %d %d %d %d", v.x, v.y, v.w, v.h))
    for _, w in ipairs(travellers(workspace)) do
        local full = w.fullscreen == 1
        if full and not spots[w.address] then
            still()
            restore(workspace)
            full = false
        end
        local b = full and spots[w.address] or boxOf(w)
        tell(string.format("win %s %d %d %d %d %d %d", w.address, b.x, b.y, b.w, b.h, full and 1 or 0, w.focus_history_id))
    end
    tell(message)
    M.peek()
    -- Si Quickshell no llega a abrir nada, no esperarle siempre
    hl.timer(function() if flying and not isCovered() then flying = nil end end, { timeout = 1500, type = "oneshot" })
end

function fly(window)
    if not window.workspace then return end
    local here = visibleWorkspace(hl.get_active_monitor())
    local shell = #(hl.get_layers({ namespace = "draqos-bar" }) or {}) > 0
    if not shell or not here or window.workspace ~= here or not window.floating or window.pinned or (window.fullscreen or 0) == 2 then
        run(hl.dsp.focus({ window = window }))
        open(window)
    elseif flying then
        flying.target = window.address
        tell("fly " .. window.address)
    elseif window.fullscreen ~= 1 then
        flying = { target = window.address }
        send("travel " .. window.address)
    end
end

-- Vista alejada
function M.overview(toggle)
    if flying then
        if toggle then tell("back") end
        return
    end
    flying = {}
    send("overview")
end
function M.landed() flying = nil end

-- Ordenar desde la vista alejada, y contarle donde quedo cada una
function M.arrange()
    still()
    M.tidy()
    hl.timer(function() send("overview") end, { timeout = 80, type = "oneshot" })
end

---------------------
-- Ordenes (atajos) --
---------------------

-- Ventana mas cercana en una direccion
local function neighbor(dirX, dirY)
    local from = hl.get_active_window()
    if not from or not from.workspace then return nil end
    local a, best, bestCost = boxOf(from), nil, nil
    for _, w in ipairs(canvasWindows(from.workspace)) do
        if w ~= from then
            local b = boxOf(w)
            local dx, dy = (b.x + b.w / 2) - (a.x + a.w / 2), (b.y + b.h / 2) - (a.y + a.h / 2)
            local along  = dx * dirX + dy * dirY
            local across = math.abs(dx * dirY) + math.abs(dy * dirX)
            if along > 0 and across <= along * 2 then
                local cost = along + across * 2
                if not bestCost or cost < bestCost then best, bestCost = w, cost end
            end
        end
    end
    return best
end

-- Con una maximizada, la vista viaja a la siguiente y tambien la maximiza
function M.focus(dirX, dirY)
    local from = hl.get_active_window()
    if from and from.fullscreen == 1 and spots[from.address] then
        local to = neighbor(dirX, dirY)
        if to then fly(to) end
        return
    end
    local to = neighbor(dirX, dirY)
    if to then run(hl.dsp.focus({ window = to })) end
end

-- Alt + Tab: a la siguiente en el orden en que se abrieron. Pulsado otra vez a
-- mitad de camino, el viaje sigue hacia la que toca
function M.cycle(step)
    local workspace = visibleWorkspace(hl.get_active_monitor())
    local list = travellers(workspace)
    if #list == 0 then return end
    table.sort(list, function(a, b) return tonumber(a.stable_id, 16) < tonumber(b.stable_id, 16) end)
    local active = hl.get_active_window()
    local current = flying and flying.target or (active and active.address)
    local at = 0
    for i, w in ipairs(list) do if w.address == current then at = i end end
    fly(list[(at - 1 + step) % #list + 1])
end

-- Elegida en el dock
function M.choose(address)
    local window = hl.get_window("address:" .. address)
    if window and M.active then fly(window) elseif window then run(hl.dsp.focus({ window = window })) end
end

function M.maximize()
    local window = hl.get_active_window()
    if not window then return end
    if window.fullscreen == 1 then restore(window.workspace) elseif window.floating and not window.pinned then maximize(window) end
end

function M.nudge(dirX, dirY)
    local window = hl.get_active_window()
    if not window then return end
    if window.floating then
        run(hl.dsp.window.move({ x = dirX * STEP, y = dirY * STEP, relative = true, window = window }))
    end
end

-- Junta todas las ventanas alrededor de la enfocada, en todas las direcciones
function M.tidy()
    endPan()
    restore(visibleWorkspace(hl.get_active_monitor()))
    local active  = hl.get_active_window()
    local monitor = hl.get_active_monitor()
    local windows = canvasWindows(visibleWorkspace(monitor))
    if #windows == 0 then return end
    local view = viewOf(monitor)
    table.sort(windows, function(a, b) return a.focus_history_id < b.focus_history_id end)
    if active and not active.floating then active = nil end
    local taken = {}
    for _, w in ipairs(windows) do
        if not isHelper(w) then taken[#taken + 1] = place(w, taken, view) end
    end
end

-- Hyprland no captura ventanas que estan del todo fuera de la pantalla. Para que
-- la vista alejada tenga sus miniaturas, se asoman un pixel por la esquina un
-- instante y vuelven a su sitio.
function M.peek()
    endPeek()
    local monitor = hl.get_active_monitor()
    if not monitor then return end
    local screen = { x = monitor.x, y = monitor.y, w = monitor.width / monitor.scale, h = monitor.height / monitor.scale }
    local list = {}
    for _, w in ipairs(canvasWindows(visibleWorkspace(monitor))) do
        if visiblePart(boxOf(w), screen) == 0 then list[#list + 1] = { window = w, x = w.at.x, y = w.at.y } end
    end
    if #list == 0 then return end
    peeking = list
    still()
    for _, p in ipairs(list) do
        run(hl.dsp.window.move({ x = math.floor(screen.x + screen.w) - 1, y = math.floor(screen.y + screen.h) - 1, window = p.window }))
    end
    hl.timer(function() if peeking == list then endPeek() end end, { timeout = 400, type = "oneshot" })
end

-- Las que usa la vista alejada de Quickshell. "x" y "y" son el punto del lienzo
-- que debe quedar en el centro de la pantalla.
function M.view(x, y)
    local monitor = hl.get_active_monitor()
    if not monitor then return end
    endPan()
    still()
    restore(visibleWorkspace(monitor))
    local view = viewOf(monitor)
    shift(canvasWindows(visibleWorkspace(monitor)), round(view.x + view.w / 2 - x), round(view.y + view.h / 2 - y))
end

local wanted        -- a la que falta darle el foco, ver focusOn

local function raise(address)
    local window = hl.get_window("address:" .. address)
    if not window then return end
    run(hl.dsp.focus({ window = window }))
    run(hl.dsp.window.alter_zorder({ mode = "top", window = window }))
end

function M.go(address)
    local window = hl.get_window("address:" .. address)
    if not window or not window.monitor then return end
    wanted = nil
    still()
    open(window)
    -- Si el mouse quedara sobre otra, al terminar el viaje tomaria el foco y se
    -- pondria encima de la maximizada
    local view = viewOf(window.monitor)
    run(hl.dsp.cursor.move({ x = round(view.x + view.w / 2), y = round(view.y + view.h / 2) }))
    raise(address)
end

function M.restore()
    still()
    restore(visibleWorkspace(hl.get_active_monitor()))
end

-- Mientras la vista alejada siga en pantalla, Hyprland le deja el teclado a ella y al
-- cerrarse lo devuelve a la ventana de antes: hay que esperar a que se vaya
function M.focusOn(address)
    wanted = address
    local turns = 0
    local function try()
        if wanted ~= address then return end
        turns = turns + 1
        if isCovered() and turns < 25 then
            hl.timer(try, { timeout = 20, type = "oneshot" })
            return
        end
        wanted = nil
        raise(address)
    end
    try()
end

function M.put(address, x, y)
    endPeek()
    still()
    local window = hl.get_window("address:" .. address)
    if window and window.floating then run(hl.dsp.window.move({ x = round(x), y = round(y), window = window })) end
end

function M.toggle()
    os.execute("mkdir -p '" .. stateDir .. "'")
    local file = io.open(stateFile, "w")
    if not file then return end
    file:write(M.active and "mosaico\n" or "lienzo\n")
    file:close()
    for _, workspace in ipairs(hl.get_workspaces() or {}) do restore(workspace) end
    run(hl.dsp.reload_config())
end

-- Tras cargar o recargar: pasa al modo elegido las ventanas que ya estaban
local function adopt()
    if not M.active then
        for _, w in ipairs(hl.get_windows() or {}) do
            if w.floating and hasTag(w) then
                run(hl.dsp.window.tag({ tag = "-" .. TAG, window = w }))
                run(hl.dsp.window.float({ action = "off", window = w }))
            end
        end
        return
    end
    for _, workspace in ipairs(hl.get_workspaces() or {}) do
        local tiled = {}
        for _, w in ipairs(hl.get_workspace_windows(workspace) or {}) do
            if w.mapped and not w.floating and (w.fullscreen or 0) == 0 then tiled[#tiled + 1] = w end
        end
        if #tiled > 0 and workspace.monitor then
            local view, taken = viewOf(workspace.monitor), {}
            table.sort(tiled, function(a, b) return a.focus_history_id < b.focus_history_id end)
            for _, w in ipairs(canvasWindows(workspace)) do taken[#taken + 1] = boxOf(w) end
            for _, w in ipairs(tiled) do
                run(hl.dsp.window.float({ action = "on", window = w }))
                taken[#taken + 1] = place(w, taken, view)
            end
        end
    end
end

-----------------
-- Instalacion --
-----------------

-- Alejarse; sin Quickshell queda la vista general de hyprexpose
local function overview(toggle)
    return function()
        if #(hl.get_layers({ namespace = "draqos-bar" }) or {}) > 0 then M.overview(toggle)
        else run(hl.dsp.exec_cmd("pkill -SIGUSR1 hyprexpose")) end
    end
end

function M.setup(mainMod)
    hl.timer(adopt, { timeout = 60, type = "oneshot" })
    hl.bind(mainMod .. " + G", M.toggle)
    if not M.active then return end

    -- Las ventanas pueden quedar fuera de la pantalla
    hl.config({ misc = { new_float_force_onscreen = 0, float_force_onscreen = 0 } })
    stillRule = hl.window_rule({ name = "lienzo-quieto", match = { class = ".*" }, no_anim = true })
    stillRule:set_enabled(false)

    -- Quickshell funde el viaje por su cuenta. Con order, queda bajo la barra y el dock
    hl.layer_rule({ name = "lienzo", match = { namespace = "^draqos-lienzo$" }, no_anim = true, order = 1 })

    hl.on("window.open", onOpen)
    hl.on("window.active", onActive)
    hl.on("window.close", onClose)
    hl.on("workspace.active", endPan)

    -- Arrastrar el fondo. El clic siempre llega tambien a lo que haya debajo
    hl.bind("mouse:272", function()
        if overEmpty() then startDrag() else endPan() end
        return { pass_event = true }
    end, { non_consuming = true })
    -- Super + arrastrar: la ventana, o la vista si es el fondo
    hl.bind(mainMod .. " + mouse:272", function()
        if overEmpty() then startDrag() return end
        endPan()
        return run(hl.dsp.window.drag())
    end)
    -- Super + rueda apretada: la vista, tambien encima de una ventana
    hl.bind(mainMod .. " + mouse:274", startDrag)
    for _, button in ipairs({ "mouse:272", "mouse:274" }) do
        hl.bind(button, release, { release = true, ignore_mods = true, non_consuming = true })
    end

    -- Tres dedos en cualquier direccion
    hl.gesture({
        fingers = 3, direction = "swipe",
        action = {
            start  = function() if newPan() then pan.swipe = true end end,
            update = function(e)
                if not pan or not pan.swipe then return end
                local dx, dy = e.delta.x * SWIPE, e.delta.y * SWIPE
                pan.vx, pan.vy = pan.vx * 0.6 + dx * 0.4, pan.vy * 0.6 + dy * 0.4
                panBy(dx, dy)
            end,
            finish = function()
                if not pan or not pan.swipe then return end
                pan.swipe, pan.released = nil, true
                pan.timer = hl.timer(tick, { timeout = TICK, type = "repeat" })
            end,
        },
    })
    hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

    -- Alejarse para ver todo
    hl.bind(mainMod .. " + Tab", overview(true))
    hl.bind(mainMod .. " + mouse_down", overview(false))
    hl.bind("mouse_down", function()
        if not overEmpty() then return { pass_event = true } end
        overview(false)()
    end)

    -- Teclado
    for key, d in pairs({ left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 } }) do
        hl.bind(mainMod .. " + " .. key, function() M.focus(d[1], d[2]) end)
        hl.bind(mainMod .. " + SHIFT + " .. key, function() M.nudge(d[1], d[2]) end, { repeating = true })
    end
    hl.bind("ALT + Tab", function() M.cycle(1) end)
    hl.bind("ALT + SHIFT + Tab", function() M.cycle(-1) end)
    hl.bind(mainMod .. " + F", M.maximize)
    hl.bind(mainMod .. " + V", hl.dsp.window.pin())     -- fija a la pantalla: no se mueve con la vista
    hl.bind(mainMod .. " + Z", M.tidy)
end

return M
