local wezterm = require 'wezterm'
local resurrect = wezterm.plugin.require("https://github.com/MLFlexer/resurrect.wezterm")
-- Use the exported state-manager API directly. The installed plugin's
-- save_*_action helpers require an unavailable top-level "resurrect" module.
local function save_named_state(kind, win, pane)
  local target = kind == 'window' and win:mux_window() or pane:tab()
  local function save(title)
    if title == nil then return end -- prompt cancelled
    title = title:match('^%s*(.-)%s*$')
    if title == '' then return end
    target:set_title(title)
    local state
    if kind == 'window' then
      state = resurrect.window_state.get_window_state(target)
    else
      state = resurrect.tab_state.get_tab_state(target)
    end
    resurrect.state_manager.save_state(state)
  end
  local title = target:get_title()
  if title and title:match('%S') then
    save(title)
  else
    win:perform_action(wezterm.action.PromptInputLine {
      description = kind == 'window' and 'Nama simpanan jendela' or 'Nama simpanan tab',
      action = wezterm.action_callback(function(_, _, entered_title)
        save(entered_title)
      end),
    }, pane)
  end
end
local save_window_action = wezterm.action_callback(function(win, pane)
  save_named_state('window', win, pane)
end)
local save_tab_action = wezterm.action_callback(function(win, pane)
  save_named_state('tab', win, pane)
end)

local config = wezterm.config_builder()
local act = wezterm.action
local ratio = 0.7
local function get_gui_window(window)
  if window.set_inner_size == nil and window.gui_window then
    return window:gui_window()
  end
  return window
end
local function center_window(window, target_width, target_height)
  local window = get_gui_window(window)
  local screen = wezterm.gui.screens().main
  if not screen then return end
  local dims = window:get_dimensions()
  local width = target_width or dims.pixel_width
  local height = target_height or dims.pixel_height
  if width < 100 or height < 100 then return end
  window:set_position((screen.x or 0) + (screen.width - width) / 2, (screen.y or 0) + (screen.height - height) / 2 - 25)
end
local function resize_window(operation)
  return function(window, pane)
    local width, height = window:get_dimensions().pixel_width, window:get_dimensions().pixel_height
    if operation == "increase" then
      width = width + 20
      height = height + 20
    elseif operation == "decrease" then
      width = math.max(200, width - 20)
      height = math.max(200, height - 20)
    end
    window:set_inner_size(width, height)
    center_window(window, width, height)
  end
end
local function adjust_window_size(key)
  return function(window, pane)
    local width, height = window:get_dimensions().pixel_width, window:get_dimensions().pixel_height
    if key == "up" then
      height = height + 20
    end
    if key == "down" then
      height = math.max(200, height - 20)
    end
    if key == "right" then
      width = width + 20
    end
    if key == "left" then
      width = math.max(200, width - 20)
    end
    window:set_inner_size(width, height)
    center_window(window, width, height)
  end
end
local function copy_or_paste(window, pane)
  local has_selection = window:get_selection_text_for_pane(pane) ~= ''
  if has_selection then
    window:perform_action(act.CopyTo 'ClipboardAndPrimarySelection', pane)
    window:perform_action(act.ClearSelection, pane)
  else
    -- window:perform_action(act.PasteFrom 'PrimarySelection', pane)
    window:perform_action(act.PasteFrom 'Clipboard', pane)
  end
end
local function initial_position(window, pane)
  center_window(window)
end
local function initial_size(window)
  local window = get_gui_window(window)
  local screen = wezterm.gui.screens().main
  if not screen then return nil, nil end
  local w = math.floor(screen.width * ratio)
  local h = math.floor(screen.height * ratio)
  window:set_inner_size(w, h)
  return w, h
end
local function restore_screen(window, pane)
  window:restore()
  wezterm.sleep_ms(50)
  local w, h = initial_size(window)
  window:perform_action(wezterm.action.ResetFontSize, pane)
  center_window(window, w, h)
  -- Mutter/XWayland settles restore() + set_inner_size() asynchronously.
  wezterm.time.call_after(0.12, function()
    pcall(center_window, window, w, h)
  end)
end
local function clear_screen(window, pane)
  -- scroll to bottom in case you aren't already
    window:perform_action(wezterm.action.ScrollToBottom, pane)
    -- get the current height of the viewport
    local height = pane:get_dimensions().viewport_rows
    -- build a string of new lines equal to the viewport height
    local blank_viewport = string.rep('\r\n', (height - 4))
    -- inject those new lines to push the viewport contents into the scrollback
    pane:inject_output(blank_viewport)
    -- send an escape sequence to clear the viewport (CTRL-L)
    pane:send_text('\x0c')
end
local function toggle_full_screen(window, pane)
  local width = window:get_dimensions().pixel_width
  local height = window:get_dimensions().pixel_height
  window:maximize()
  wezterm.sleep_ms(50)
  local width_max = window:get_dimensions().pixel_width
  local height_max = window:get_dimensions().pixel_height

  if(width == width_max and height == height_max) then
    window:restore()
  end
end
config.disable_default_key_bindings = true
config.mouse_bindings = {
  {
    event = { Up = { streak = 1, button = 'Left' } },
    mods = 'CTRL',
    action = wezterm.action.OpenLinkAtMouseCursor,
  },
  {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = 'NONE',
    action = act.ScrollByCurrentEventWheelDelta,
  },
  {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = 'NONE',
    action = act.ScrollByCurrentEventWheelDelta,
  },
  {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = 'ALT',
    action = act.ScrollByLine(-10),
  },
  {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = 'ALT',
    action = act.ScrollByLine(10),
  },
  {
    event = { Up = { streak = 1, button = 'Right' } },
    mods = 'CTRL',
    action = act.CopyTo 'ClipboardAndPrimarySelection',
  },
  {
    event = { Up = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = wezterm.action_callback(copy_or_paste),
  },
  {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = 'CTRL',
    action = wezterm.action_callback(resize_window("increase"))
  },
  {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = 'CTRL',
    action = wezterm.action_callback(resize_window("decrease"))
  }
}
-- -- config.leader = { key = 'A', mods = 'CTRL', timeout_milliseconds = 5000 }
config.keys = {
  -- Clipboard & SIGINT
  { key = 'c', mods = 'CTRL', action = act.CopyTo 'ClipboardAndPrimarySelection' },
  { key = 'C', mods = 'CTRL|SHIFT', action = act.SendString '\x03' },
  { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },

  -- Search, Copy Mode & Palette
  { key = 'F', mods = 'CTRL|SHIFT', action = act.Search { CaseInSensitiveString = '' } },
  { key = 'X', mods = 'CTRL|SHIFT', action = act.ActivateCopyMode },
  { key = 'p', mods = 'CTRL|SHIFT', action = act.ActivateCommandPalette },

  -- Tab & Pane
  { key = 't', mods = 'CTRL', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'Tab', mods = 'CTRL', action = act.ActivateLastTab },
  { key = 'W', mods = 'CTRL|SHIFT', action = act.CloseCurrentTab { confirm = true } },
  { key = 'w', mods = 'CTRL', action = act.CloseCurrentPane { confirm = false } },
  {
    key = '\\',
    mods = 'CTRL',
    action = act.SplitPane { direction = 'Right', size = { Percent = 50 } },
  },
  {
    key = '|',
    mods = 'CTRL|SHIFT',
    action = act.SplitPane { direction = 'Down', size = { Percent = 50 } },
  },
  { key = 'LeftArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Left' },
  { key = 'RightArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Right' },
  { key = 'UpArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Up' },
  { key = 'DownArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Down' },
  { key = 'Z', mods = 'CTRL|SHIFT', action = act.TogglePaneZoomState },

  -- Scroll & Clear
  { key = 'PageUp', mods = 'CTRL|SHIFT', action = act.ScrollToTop },
  { key = 'PageDown', mods = 'CTRL|SHIFT', action = act.ScrollToBottom },
  { key = 'UpArrow', mods = 'CTRL', action = act.ScrollByLine(-1) },
  { key = 'DownArrow', mods = 'CTRL', action = act.ScrollByLine(1) },
  { key = 'UpArrow', mods = 'CTRL|SHIFT', action = act.ScrollByLine(-5) },
  { key = 'DownArrow', mods = 'CTRL|SHIFT', action = act.ScrollByLine(5) },
  { key = 'PageUp', mods = 'SHIFT', action = act.ScrollByPage(-1) },
  { key = 'PageDown', mods = 'SHIFT', action = act.ScrollByPage(1) },
  {
    key = 'l',
    mods = 'CTRL',
    action = act.Multiple {
      wezterm.action_callback(clear_screen),
    },
  },
  {
    key = 'K',
    mods = 'CTRL|SHIFT',
    action = act.Multiple {
      act.ClearScrollback 'ScrollbackAndViewport',
      act.SendKey { key = 'l', mods = 'CTRL' },
    },
  },

  -- Window & Font
  { key = 'n', mods = 'CTRL', action = act.SpawnWindow },
  { key = 'q', mods = 'ALT', action = act.QuitApplication },
  { key = 'Enter', mods = 'ALT', action = wezterm.action_callback(toggle_full_screen) },
  { key = 'r', mods = 'ALT', action = wezterm.action_callback(restore_screen) },
  { key = 'R', mods = 'CTRL|SHIFT', action = act.ReloadConfiguration },
  { key = 'l', mods = 'CTRL|ALT', action = act.ShowDebugOverlay },
  { key = '=', mods = 'CTRL', action = act.IncreaseFontSize },
  { key = '-', mods = 'CTRL', action = act.DecreaseFontSize },
  { key = 'UpArrow', mods = 'ALT|SHIFT', action = wezterm.action_callback(adjust_window_size("up")) },
  { key = 'DownArrow', mods = 'ALT|SHIFT', action = wezterm.action_callback(adjust_window_size("down")) },
  { key = 'RightArrow', mods = 'ALT|SHIFT', action = wezterm.action_callback(adjust_window_size("right")) },
  { key = 'LeftArrow', mods = 'ALT|SHIFT', action = wezterm.action_callback(adjust_window_size("left")) },

  -- Session Resurrect
  {
    key = 'w',
    mods = 'ALT',
    action = wezterm.action_callback(function(win, pane)
      resurrect.state_manager.save_state(resurrect.workspace_state.get_workspace_state())
    end),
  },
  { key = 'W', mods = 'ALT|SHIFT', action = save_window_action },
  { key = 'T', mods = 'ALT|SHIFT', action = save_tab_action },
  {
    key = 's',
    mods = 'ALT',
    action = wezterm.action_callback(function(win, pane)
      resurrect.state_manager.save_state(resurrect.workspace_state.get_workspace_state())
      win:perform_action(save_window_action, pane)
    end),
  },
  {
    key = 'R',
    mods = 'ALT|SHIFT',
    action = wezterm.action_callback(function(win, pane)
      resurrect.fuzzy_loader.fuzzy_load(win, pane, function(id, label)
        local type = string.match(id, "^([^/]+)") -- match before '/'
        id = string.match(id, "([^/]+)$") -- match after '/'
        id = string.match(id, "(.+)%..+$") -- remove file extention
        local opts = {
          relative = true,
          restore_text = true,
          on_pane_restore = resurrect.tab_state.default_on_pane_restore,
        }
        if type == "workspace" then
          local state = resurrect.state_manager.load_state(id, "workspace")
          resurrect.workspace_state.restore_workspace(state, opts)
        elseif type == "window" then
          local state = resurrect.state_manager.load_state(id, "window")
          resurrect.window_state.restore_window(pane:window(), state, opts)
        elseif type == "tab" then
          local state = resurrect.state_manager.load_state(id, "tab")
          resurrect.tab_state.restore_tab(pane:tab(), state, opts)
        end
      end)
    end),
  },
}

config.color_schemes = {
  ["custom1"] = {
    foreground = "#eff5ff",
    background = "#00082E",
    cursor_bg = "#ffce66",
    cursor_fg = "#1d0f48",
    cursor_border = "#ffce66",
    selection_bg = "#1c31b1",
    selection_fg = "#ccdeff",
    scrollbar_thumb = '#e64d80',
    split = '#e64d80',

    ansi = {
      "#18143b", "#d6432c", "#0fb89b", "#f57c0a", "#6374ee", "#e75485", "#199dc9", "#d8c6e8",
    },
    brights = {
      "#796ee6", "#ff9b8c", "#3bed9d", "#ffce66", "#8598ff", "#fc819c", "#3fd2f5", "#f2ebfa",
    },
    
    -- ansi = {
    --   "#1d0f48", "#e64d80", "#0BB973", "#f0c674",
    --   "#1c31b1", "#6a0bff", "#31658C", "#ccdeff",
    -- },
    -- brights = {
    --   "#4b26bc", "#FB3D66", "#6BB48D", "#ffe0a5",
    --   "#3f6cff", "#7B1FA2", "#0277BD", "#ccdeff",
    -- },

    -- Perbaikan struktur tambahan
    indexed = { [136] = '#af8700' },
    compose_cursor = 'orange',

    copy_mode_active_highlight_bg = { Color = '#3bed9d' },
    copy_mode_active_highlight_fg = { Color = '#050514' },
    copy_mode_inactive_highlight_bg = { Color = '#ffce66' },
    copy_mode_inactive_highlight_fg = { Color = '#000000' },

    quick_select_label_bg = { Color = '#ffce66' },
    quick_select_label_fg = { Color = '#000000' },
    quick_select_match_bg = { Color = '#1c31b1' },
    quick_select_match_fg = { Color = '#eff5ff' },
  }
}
config.inactive_pane_hsb = {
  saturation = 0.7,
  brightness = 0.5,
}
config.animation_fps=30
config.status_update_interval = 250
config.default_cursor_style = 'BlinkingBlock'
-- config.cursor_thickness = '1.5px'
config.cursor_blink_rate = 500
config.cursor_blink_ease_in = 'Linear'
config.cursor_blink_ease_out = 'Linear'
config.color_scheme = "custom1"
config.window_background_gradient = {
  colors = { '#2c001c', '#02002b' },
  orientation = {
    Radial = {
      
      cx = 0.8,

      cy = 0.5,
   
      radius = 0.95,
    },
  },
}
config.window_frame = {
  font = wezterm.font { family = 'Cascadia Mono', stretch = 'Expanded' ,weight = 'Black' },
  font_size = 10,
  active_titlebar_bg = 'rgba(0,0,0,0)',
  inactive_titlebar_bg = 'rgba(0,0,0,0)',
  border_left_width = '2px',
  border_right_width = '2px',
  border_top_height = '2px',
  border_bottom_height = '2px',
  border_left_color = '#3d46ee',
  border_right_color = '#3d46ee',
  border_top_color = '#3d46ee',
  border_bottom_color = '#3d46ee',
}
config.colors = {
  tab_bar = {
    background = '#0b0022',
    active_tab = {
      bg_color = '#3870f9',
      fg_color = '#050514',

      intensity = 'Normal',

      underline = 'None',

      italic = false,

      strikethrough = false,
    },

    inactive_tab = {
      bg_color = '#d12d6c',
      fg_color = '#050514',
    },

    inactive_tab_hover = {
      bg_color = '#3870f9',
      fg_color = '#050514',
      italic = false,
    },

    new_tab = {
      bg_color = '#ffce66',
      fg_color = '#050514',
    },

    new_tab_hover = {
      bg_color = '#050514',
      fg_color = '#ffce66',
      italic = true,

    },
  },
}
config.anti_alias_custom_block_glyphs = true
config.use_fancy_tab_bar =  true
config.tab_max_width = 15
config.show_close_tab_button_in_tabs = false
config.show_tab_index_in_tab_bar = false
config.tab_bar_at_bottom = true
config.window_padding={
  left=10,
  right=6,
  top=20,
  bottom=20
}
config.window_background_opacity = 0.95
config.font=wezterm.font_with_fallback({
  {family = "FiraCode Nerd Font", weight = 'Medium'},'MesloLGS NF','JetBrains Mono','Symbols Nerd Font Mono','Noto Color Emoji'
})
config.enable_scroll_bar = true
config.scrollback_lines = 50000
config.font_size=9
config.cell_width = 0.9
config.line_height = 1
config.window_decorations = 'NONE'
config.command_palette_bg_color = "rgb(15,8,36,0.8)"
config.command_palette_fg_color = "#f0c674"
config.command_palette_font_size = 10
config.command_palette_rows = 20
-- config.initial_cols = 100
-- config.initial_rows = 30

local function program_name(value)
  if not value or value == '' then return nil end
  local name = value:match('^%s*(%S+)')
  if not name then return nil end
  return (name:gsub('^[' .. string.char(34, 39) .. ']', ''):gsub('[' .. string.char(34, 39) .. ']$', ''):gsub('.*[/\\]', ''))
end

function tab_title(tab)
  local active = tab.active_pane or {}
  local vars = active.user_vars or {}
  -- Zsh command metadata works through the Inshellisense PTY; inspecting the
  -- outer foreground process would otherwise report its Node wrapper.
  local title = program_name(vars.WEZTERM_ACTIVE_PROG) or program_name(vars.WEZTERM_PROG) or program_name(vars.PROG)
    or program_name(vars.WEZTERM_SHELL)
    or program_name(active.foreground_process_name) or active.title or tab.tab_title or 'Untitled'
  title = wezterm.truncate_right(title, 14)
  return ' ' .. '\u{ee15}' .. ' ' .. title .. string.rep(' ', math.max(0, 14 - wezterm.column_width(title)))
end
wezterm.on('format-tab-title',function(tab, tabs, panes, config, hover, max_width,pane)
    local title = tab_title(tab)
    return title
  end
)
-- wezterm.on("gui-startup", function(cmd)
--   local cwd = cmd and cmd.cwd or nil
-- 	local screen = wezterm.gui.screens().main
-- 	local ratio = 0.7
-- 	local window_width, window_height = screen.width * ratio, screen.height * ratio
-- 	local tab, pane, spawn_window = wezterm.mux.spawn_window({
--     -- position = { x = (screen.width - window_width) / 2, y = (screen.height - window_height) / 2 - 25 },
--     width = math.floor(window_width / 7),
--     height = math.floor(window_height / 15),
--     cwd = cwd,
-- 	})
--   local window = spawn_window:gui_window()
--   initial_position(window,pane)
-- 	-- window:set_inner_size(window_width, window_height)
--   -- local active_pane = window:active_pane():get_dimensions()
--   window:set_config_overrides({
--     initial_cols = math.floor(window_width / 7),
--     initial_rows = math.floor(window_height / 15),
--   })
-- end)

-- Each new GUI window must initialize, including Ctrl+N windows in an
-- already-running process. GLOBAL retains the guard across config reloads.
local function initialize_window_once(window)
  local initialized = wezterm.GLOBAL.alwi_initialized_windows or {}
  local id = tostring(window:window_id())
  if initialized[id] then return end
  initialized[id] = true
  wezterm.GLOBAL.alwi_initialized_windows = initialized
  initial_size(window)
  -- set_inner_size is asynchronous; position after the requested size settles.
  wezterm.time.call_after(0.2, function()
    local ok, err = pcall(initial_position, window)
    if not ok then wezterm.log_warn('Initial window positioning: ' .. tostring(err)) end
  end)
end

wezterm.on("gui-startup", function(cmd)
  wezterm.mux.spawn_window({ cwd = cmd and cmd.cwd or nil })
end)

wezterm.on('window-config-reloaded', function(window, pane)
  initialize_window_once(window)
end)

-- Auto-centering on window-resized was removed because calling set_position
-- during resize conflicts with GNOME tiling/snap and XWayland minimize
-- transitions. Startup (initialize_window_once) and Alt+R (restore_screen)
-- still center the window.

-- Read the desktop indicator independently of IME key events, which can
-- carry empty LED flags on X11. Cache one read per 250 ms across windows.
local function capslock_is_on(window)
  local _, leds = window:keyboard_modifiers()
  local native = string.match(leds or '', 'CAPS_LOCK') ~= nil
  if not os.getenv('DISPLAY') then return native end
  local now = math.floor(tonumber(wezterm.time.now():format('%s%.3f')) * 4)
  local cached = wezterm.GLOBAL.alwi_caps_xkb or {}
  if cached.checked ~= now then
    local ok, success, stdout = pcall(wezterm.run_child_process, {
      '/usr/bin/python3', wezterm.config_dir .. '/caps-state.py',
    })
    cached = { checked = now }
    if ok and success then
      local state = stdout:match('^%s*(%a+)%s*$')
      if state == 'on' or state == 'off' then cached.on = state == 'on' end
    end
    wezterm.GLOBAL.alwi_caps_xkb = cached
  end
  if cached.on ~= nil then return cached.on end
  return native
end

wezterm.on('update-status', function(window, pane)
  local tab = pane:tab()
  local cols = tab and tab:get_size().cols or 80
  local vars = pane:get_user_vars() or {}
  local caps_on = capslock_is_on(window)
  local elements = {}
  local used = 0
  local function add(content, fg, bg)
    table.insert(elements, { Foreground = { Color = bg } })
    table.insert(elements, { Text = utf8.char(0xe0b2) })
    table.insert(elements, { Foreground = { Color = fg or '#050514' } })
    table.insert(elements, { Background = { Color = bg } })
    table.insert(elements, { Text = content })
    used = used + wezterm.column_width(content) + 1
  end
  -- Always retain the original full Caps Lock label next to the mode.
  if caps_on then
    add(' Capslock ON ', '#00082E', '#ffce66')
  end
  local mode = window:active_key_table()
  if mode == 'search_mode' then
    add(cols < 45 and ' S ' or ' SEARCH ', nil, '#ffce66')
  elseif mode == 'copy_mode' then
    add(cols < 45 and ' C ' or ' COPY ', nil, '#0788b3')
  else
    add(cols < 45 and ' N ' or ' NORMAL ', nil, '#13ec8b')
  end
  local budget = math.max(used, math.floor(cols * 0.45))
  if window:leader_is_active() and used + 12 <= budget then
    add(' LEADER ON ', '#00082E', '#ffce66')
  end
  if program_name(vars.WEZTERM_PROG) == 'sudo' and used + 7 <= budget then
    add(' SUDO ', '#00082E', '#d12d6c')
  end
  window:set_right_status(wezterm.format(elements))
end)

-- -- config.default_prog = { "zsh" }
config.exit_behavior="CloseOnCleanExit"
config.adjust_window_size_when_changing_font_size = false
config.enable_wayland = false
-- config.automatically_reload_config = false
return config
