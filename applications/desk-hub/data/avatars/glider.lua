-- Name: Glider
-- Slapstick folded-memo paper plane: waste-ball crumple, lawn-dart crash, origami boat & wall bonk.
local M, H = math, hub
local sin, cos, abs, fl, mx, mn, pi = M.sin, M.cos, M.abs, M.floor, M.max, M.min, M.pi
local D, R = H.draw, H.rig
local P = {
  x = 50, vx = 0, lift = 4, vy = 0, squash = 1, lean = 0, head = 0,
  arm_l = 0, arm_r = 0, extra = 0, stride = 0, facing = 1, flap = 0, bank = 0, twirl = 0, face = 0,
  frame = 0, age = 0, dur = 48, ai = false, mood = "idle", choreo = "none",
}
local CAPS = {
  idle = "Not today, trash can!", calm = "Holding pattern.", land = "Paperclipped & parked.",
  sleep = "Paperclipped... zzz", snooze = "Paperclipped... zzz",
  soar = "Thermal updraft!!", swoop = "Buzzing the desk!",
  cheer = "Victory flyby!!", barrel = "Barrel roll!! Confetti!", twirl = "Loop-de-loop!!",
  hurry = "Urgent airmail!! Go!!", airmail = "Priority airmail!!", panic = "MAYDAY!! SCRAMBLE!!",
  alert = "Turbulence ahead!!", stall = "Whoa!! Stall warning!",
  bonk = "Who put a bezel there?!", nosedive = "Calculated landing.",
  rain = "Captain Glider! Ahoy!", boat = "Origami boat! Unsinkable!", soggy = "Folding emergency boat!",
  sad = "Even missed the bin...", crumple = "Officially a trash wad...",
  behind = "Crumpled... comeback?", loss = "Tossed in the scrap pile", worried = "Crosswind jitter...",
}

R.reset(4)
if R.set_acts then R.set_acts({
  idle = {"soar", "nosedive", "twirl", "bonk", "barrel", "swoop", "land"},
  open = {"soar", "nosedive", "twirl", "bonk", "barrel", "swoop", "airmail", "crumple", "boat", "land", "snooze"},
  cheer = {"barrel", "twirl", "soar"},
  sad = {"crumple", "nosedive"},
  worried = {"stall", "bonk", "crumple"},
  rain = {"boat", "crumple"},
  panic = {"airmail", "bonk", "nosedive"},
  hurry = {"airmail", "swoop", "bonk"},
  quiet = {"land", "soar"},
  night = {"land", "snooze"},
}) end

local land_t, ball_t, boat_t, roll_ph = 0, 0, 0, 0
local bin_x, conf_burst = 18, false
local trail = {
  {x = 42, y = 24, ok = false}, {x = 42, y = 24, ok = false},
  {x = 42, y = 24, ok = false}, {x = 42, y = 24, ok = false},
  {x = 42, y = 24, ok = false}, {x = 42, y = 24, ok = false},
}
local confetti = {
  {x = 50, y = 20, vx = 0, vy = 0, life = 0, ph = 0},
  {x = 50, y = 20, vx = 0, vy = 0, life = 0, ph = 1},
  {x = 50, y = 20, vx = 0, vy = 0, life = 0, ph = 2},
  {x = 50, y = 20, vx = 0, vy = 0, life = 0, ph = 3},
  {x = 50, y = 20, vx = 0, vy = 0, life = 0, ph = 4},
}
local trail_idx = 0

local function rd(n) return fl(n + 0.5) end
local function clamp(v, a, b) return v < a and a or v > b and b or v end
local function lerp(a, b, t) return a + (b - a) * t end

local function is_sad()
  return P.face == 8 or P.mood == "sad" or P.mood == "behind" or P.mood == "loss"
    or P.mood == "sulk" or P.mood == "crumple"
end

local function is_boat_mood()
  return P.mood == "boat" or P.mood == "rain" or P.mood == "soggy"
end

local function is_landed_mood()
  return P.face == 4 or P.mood == "sleep" or P.mood == "snooze" or P.mood == "land" or P.mood == "calm"
end

local function clear_trail()
  for i = 1, 6 do trail[i].ok = false end
end

local function step(e, ctx)
  if e ~= "tick" then return end
  R.step(P, ctx)
  if ctx and ctx.avoid_x and abs(bin_x - ctx.avoid_x) < 24 then
    bin_x = ctx.avoid_x < 48 and 74 or 18
  end

  local want_land = is_landed_mood() and 1 or 0
  local want_boat = (not is_landed_mood()) and is_boat_mood() and 1 or 0
  local want_ball = (not is_landed_mood() and not is_boat_mood()) and is_sad() and 1 or 0

  land_t = clamp(land_t + (want_land - land_t) * 0.25, 0, 1)
  if land_t > 0.95 and want_land == 1 then land_t = 1 elseif land_t < 0.02 and want_land == 0 then land_t = 0 end
  boat_t = clamp(boat_t + (want_boat - boat_t) * 0.26, 0, 1)
  if boat_t < 0.02 and want_boat == 0 then boat_t = 0 end
  ball_t = clamp(ball_t + (want_ball - ball_t) * 0.28, 0, 1)
  if ball_t < 0.02 and want_ball == 0 then ball_t = 0 end

  if P.mood == "barrel" or P.mood == "cheer" then
    roll_ph = (roll_ph + 0.36) % (2 * pi)
  else
    roll_ph = roll_ph * 0.72
  end

  -- Hole-punch confetti burst on celebratory aerobatics
  local celebratory = P.mood == "barrel" or P.mood == "twirl" or P.mood == "cheer"
  local age = P.age or 0
  if not celebratory or age < 6 then
    conf_burst = false
  elseif not conf_burst then
    conf_burst = true
    local dir = P.facing >= 0 and 1 or -1
    local min_y = (ctx and ctx.no_sky) and 14 or 8
    local sy = clamp(24 - P.lift * 0.5, min_y, 30)
    for i = 1, 5 do
      local c = confetti[i]
      c.x = clamp(P.x - dir * 5, 10, 90)
      c.y = sy
      c.vx = (-dir * (0.4 + i * 0.28)) + (i % 2 == 0 and 0.45 or -0.35)
      c.vy = -0.6 - (i % 3) * 0.35
      c.life = 22 + i * 3
      c.ph = i * 1.3
    end
  end
  for i = 1, 5 do
    local c = confetti[i]
    if c.life > 0 then
      c.life = c.life - 1
      c.x = clamp(c.x + c.vx + sin(P.frame * 0.35 + c.ph) * 0.35, 4, 96)
      c.vx = c.vx * 0.92
      c.vy = mn(0.65, c.vy + 0.09)
      c.y = c.y + c.vy
    end
  end

  -- Pre-allocated 6-slot flight contrail (suppressed when landed, wadded, boat, or crashing)
  local quiet_trail = land_t > 0.4 or ball_t > 0.3 or boat_t > 0.3
    or P.mood == "nosedive" or P.mood == "bonk"
  if quiet_trail then
    clear_trail()
  elseif P.frame % 2 == 0 then
    local dir = P.facing >= 0 and 1 or -1
    local tw = P.twirl or 0
    local loop_dx, loop_dy = 0, 0
    if tw > 0 then
      local th = tw * 2 * pi
      loop_dx = dir * sin(th) * 8.5
      loop_dy = -(1 - cos(th)) * ((ctx and ctx.no_sky) and 3.0 or 4.5)
    end
    local ground = 37
    local min_y = (ctx and ctx.no_sky) and 17.5 or 7.5
    local boost = P.mood == "soar" and 2.2 or P.mood == "swoop" and -2.8 or 0
    local fy = clamp(ground - 11.0 - P.lift * 0.65 - boost + sin(P.frame * 0.18) * 1.1, min_y, ground - 6.0)
    local by = clamp(fy + loop_dy, min_y, ground - 3.5)
    local bx = clamp(P.x + P.lean * 2.5 + P.vx * 1.2 + loop_dx, 14, 86)
    trail_idx = trail_idx % 6 + 1
    local slot = trail[trail_idx]
    slot.x = bx - dir * 8.0
    slot.y = by
    slot.ok = true
  end
end

local function draw_wastebasket(ground, min_sky)
  local top_y = mx(min_sky + 2, ground - 10)
  local bot_y = ground - 1
  D.span(top_y, bin_x - 6, bin_x + 6)
  D.line(bin_x - 5.2, top_y, bin_x - 3.6, bot_y, 0)
  D.line(bin_x + 5.2, top_y, bin_x + 3.6, bot_y, 0)
  D.span(bot_y, bin_x - 3.6, bin_x + 3.6)
  -- Cross-hatched office wire mesh
  D.line(bin_x - 4.5, top_y + 1, bin_x + 3.0, bot_y, 0)
  D.line(bin_x + 4.5, top_y + 1, bin_x - 3.0, bot_y, 0)
  D.span(rd((top_y + bot_y) * 0.5), bin_x - 4.3, bin_x + 4.3)
end

local function draw_eye(ex, ey, dir, face, sad_droop)
  local f = sad_droop and 8 or face
  if f == 1 or f == 6 then
    D.span(ey - 1, ex, ex); D.span(ey, ex - 1, ex - 1); D.span(ey, ex + 1, ex + 1)
  elseif f == 2 then
    D.oval(ex, ey, 1.3, 1.3); D.span(ey, ex, ex, "0")
  elseif f == 4 or f == 7 then
    D.span(ey, ex - 1, ex + 1)
  elseif f == 5 then
    D.span(ey - 1, ex - 1, ex - 1); D.span(ey + 1, ex + 1, ex + 1)
    D.span(ey - 1, ex + 1, ex + 1); D.span(ey + 1, ex - 1, ex - 1)
    D.span(ey, ex, ex)
  elseif f == 8 then
    D.line(ex - dir, ey - 0.5, ex + dir, ey + 0.5, 0)
  else
    D.rect(ex, ey - 1, ex, ey)
  end
end

local function draw_waste_ball(bx, by, ground, cols, face, fr, min_sky, dizzy_stars)
  bx = clamp(bx, 9, cols - 9)
  by = clamp(by, min_sky + 5, ground - 4.0)
  local sw = mx(2, rd(4.6 - (ground - by) * 0.14))
  D.span(ground - 1, bx - sw, bx + sw)

  -- Lumpy wadded paper-ball silhouette (black outline + white crumpled interior)
  D.oval(bx, by, 4.6, 3.8)
  D.oval(bx - 2.0, by - 1.2, 2.7, 2.4)
  D.oval(bx + 2.1, by - 0.9, 2.6, 2.3)
  D.oval(bx, by, 3.5, 2.7, "0")
  D.oval(bx - 1.6, by - 0.9, 1.8, 1.5, "0")
  D.oval(bx + 1.7, by - 0.6, 1.7, 1.5, "0")

  -- Internal paper crinkle creases
  D.line(bx - 3.2, by + 1.0, bx - 1.0, by + 2.1, 0)
  D.line(bx + 0.8, by - 2.2, bx + 2.8, by - 0.6, 0)
  D.line(bx - 0.8, by - 2.4, bx + 0.2, by - 1.2, 0)

  -- Peeking eyes inside the crumpled folds
  local ey = by + 0.2
  if face == 5 then
    D.span(ey - 1, bx - 2.2, bx - 2.2); D.span(ey + 1, bx - 0.8, bx - 0.8)
    D.span(ey - 1, bx - 0.8, bx - 0.8); D.span(ey + 1, bx - 2.2, bx - 2.2)
    D.span(ey - 1, bx + 0.8, bx + 0.8); D.span(ey + 1, bx + 2.2, bx + 2.2)
    D.span(ey - 1, bx + 2.2, bx + 2.2); D.span(ey + 1, bx + 0.8, bx + 0.8)
  else
    D.line(bx - 2.4, ey + 0.4, bx - 0.8, ey - 0.4, 0)
    D.line(bx + 0.8, ey - 0.4, bx + 2.4, ey + 0.4, 0)
  end

  if dizzy_stars then
    local a1 = fr * 0.45
    local s1x, s1y = clamp(bx + cos(a1) * 5.2, 4, cols - 4), mx(min_sky + 1, by - 5.2 + sin(a1) * 1.1)
    local s2x, s2y = clamp(bx - cos(a1) * 5.2, 4, cols - 4), mx(min_sky + 1, by - 5.2 - sin(a1) * 1.1)
    D.span(s1y, s1x - 1, s1x + 1); D.span(s1y - 1, s1x, s1x); D.span(s1y + 1, s1x, s1x)
    D.span(s2y, s2x, s2x)
  elseif fr % 12 < 5 then
    D.span(mx(min_sky + 1, by - 5.5 - (fr % 3)), bx + 4, bx + 4)
  end
end

local function draw_origami_boat(bx, ground, cols, dir, fr, min_sky)
  bx = clamp(bx, 12, cols - 12)
  local bob = sin(fr * 0.22) * 0.65
  local hy = ground - 2.4 + bob
  local peak_y = mx(min_sky + 1, hy - 8.4)
  -- Center folded triangular peak (opaque white + black outline + center crease)
  D.tri(bx - 3.8, hy - 2.4, bx + 3.8, hy - 2.4, bx + bob * 0.9, peak_y, "0")
  D.line(bx - 3.8, hy - 2.4, bx + bob * 0.9, peak_y, 0)
  D.line(bx + 3.8, hy - 2.4, bx + bob * 0.9, peak_y, 0)
  D.line(bx, hy - 2.4, bx + bob * 0.9, peak_y, 0)
  -- Trapezoidal paper boat hull
  D.tri(bx - 8.6, hy - 2.4, bx + 8.6, hy - 2.4, bx - 5.0, hy + 1.0, "0")
  D.tri(bx + 8.6, hy - 2.4, bx - 5.0, hy + 1.0, bx + 5.0, hy + 1.0, "0")
  D.line(bx - 8.6, hy - 2.4, bx + 8.6, hy - 2.4, 0)
  D.line(bx - 8.6, hy - 2.4, bx - 5.0, hy + 1.0, 0)
  D.line(bx + 8.6, hy - 2.4, bx + 5.0, hy + 1.0, 0)
  D.line(bx - 5.0, hy + 1.0, bx + 5.0, hy + 1.0, 0)
  D.line(bx - 3.8, hy - 2.4, bx - 2.6, hy + 0.8, 0)
  D.line(bx + 3.8, hy - 2.4, bx + 2.6, hy + 0.8, 0)
  -- Happy sailor eye on the bow + water ripples along desk
  draw_eye(bx + dir * 4.4, hy - 1.0, dir, 1, false)
  local woff = (fr % 6) * 0.8
  D.span(ground - 1, clamp(bx - 10 + woff, 3, cols - 3), clamp(bx - 7 + woff, 3, cols - 3))
  D.span(ground - 1, clamp(bx + 6 - woff, 3, cols - 3), clamp(bx + 9 - woff, 3, cols - 3))
end

local function draw_paperclip(bx, by, min_sky)
  local cy = mx(min_sky + 1, by - 2.2)
  -- Oversized looped wire paperclip resting across the plane's spine
  D.line(bx - 3.5, cy - 1.2, bx + 3.2, cy - 1.2, 0)
  D.line(bx - 3.5, cy + 1.2, bx + 2.5, cy + 1.2, 0)
  D.line(bx - 4.3, cy - 0.4, bx - 4.3, cy + 0.4, 0)
  D.line(bx + 3.8, cy - 0.5, bx + 3.8, cy + 0.5, 0)
  D.line(bx - 2.2, cy + 0.1, bx + 2.2, cy + 0.1, 0)
end

local function draw_dart(bx, by, dir, ang, bk, scale_x, face, sad_droop, min_sky, ground)
  local ca, sa = cos(ang), sin(ang)
  local fx, fy = dir * ca, -sa
  local ux, uy = -dir * sa, -ca
  local function pt(fwd, up)
    return bx + fx * (fwd * scale_x) + ux * up, clamp(by + fy * (fwd * scale_x) + uy * up, min_sky, ground - 1)
  end

  local nx, ny = pt(10.5, 0.0)
  local wux, wuy = pt(-7.6, 3.9 + bk * 1.5)
  local sx, sy = pt(-8.2, 0.3)
  local wlx, wly = pt(-6.2, -2.3 + bk * 1.0)
  local kx, ky = pt(-5.0, -4.3 + mx(0, bk) * 0.5)

  D.tri(nx, ny, wux, wuy, sx, sy, "0")
  D.tri(nx, ny, sx, sy, wlx, wly, "0")
  D.tri(nx, ny, wlx, wly, kx, ky)

  D.line(nx, ny, wux, wuy, 0)
  D.line(wux, wuy, sx, sy, 0)
  D.line(nx, ny, sx, sy, 0)
  D.line(nx, ny, wlx, wly, 0)
  D.line(sx, sy, wlx, wly, 0)
  D.line(nx, ny, kx, ky, 0)
  D.line(kx, ky, wlx, wly, 0)

  local ex, ey = pt(1.4, 0.9)
  draw_eye(ex, ey, dir, face, sad_droop)
  return nx, ny, wux, wuy, sx, sy, wlx, wly
end

local function draw_rig(opts)
  opts = opts or {}
  local cols = opts.cols or 100
  local ground = opts.ground or 37
  local fr, cx, lift = P.frame, P.x, P.lift
  local age = P.age or (fr % 48)
  local dir = P.facing >= 0 and 1 or -1
  local sad_droop = is_sad()
  local asleep = P.face == 4 or P.mood == "sleep" or P.mood == "snooze"
  local min_sky = opts.no_sky and 11 or 3

  if not opts.no_floor then D.span(ground, 1, cols) end
  if not opts.no_props then draw_wastebasket(ground, min_sky) end

  -- 1. Emergency origami paper boat in rain/soggy mood
  if boat_t > 0.45 then
    draw_origami_boat(cx, ground, cols, dir, fr, min_sky)
    return
  end

  -- 2. Sad / Loss / Crumple: wadded paper-waste-ball (misses wastebasket rim when props are on!)
  if ball_t > 0.45 then
    local bx, by = cx, ground - 4.2
    if not opts.no_props then
      local rim_x, rim_y = bin_x + (bin_x < 50 and 5 or -5), mx(min_sky + 5, ground - 11.5)
      local rest_x = bin_x + (bin_x < 50 and 11 or -11)
      if age < 12 then
        local u = age / 12
        bx = lerp(cx, rim_x, u)
        by = lerp(ground - 10, rim_y, u) - sin(u * pi) * 4.0
      elseif age < 24 then
        local u = (age - 12) / 12
        bx = lerp(rim_x, rest_x, u)
        by = lerp(rim_y, ground - 4.2, u) - sin(u * pi) * 3.2
        if age <= 15 then
          D.span(mx(min_sky + 1, rim_y - 2), rim_x - 2, rim_x - 1)
          D.span(mx(min_sky + 1, rim_y - 2), rim_x + 1, rim_x + 2)
        end
      else
        local bounce = age < 32 and abs(sin((age - 24) * 0.45)) * 1.8 or 0
        bx = rest_x
        by = ground - 4.2 - bounce
      end
    else
      local bounce = age < 18 and abs(sin(age * 0.42)) * (1 - age / 18) * 6.5 or 0
      by = ground - 4.2 - bounce
    end
    draw_waste_ball(bx, by, ground, cols, 8, fr, min_sky, false)
    return
  end

  -- 3. 3-phase "broken" stunt: steep stall -> vertical nose-plant -> collapses into dizzy waste-ball
  if P.mood == "nosedive" then
    local bx = clamp(cx, 16, cols - 16)
    if age < 12 then
      local u = age / 12
      local by = clamp(ground - 13 - u * 4.5, min_sky + 8, ground - 8)
      local nx, ny = draw_dart(bx, by, dir, 0.85, 0.1, 1.0, age >= 8 and 2 or 1, false, min_sky, ground)
      if age >= 8 then
        local ax = clamp(nx + dir * 3.5, 4, cols - 4)
        local ay = mx(min_sky + 3, ny - 1)
        D.line(ax, ay - 2, ax, ay, 0); D.span(ay + 2, ax, ax)
      end
    elseif age < 26 then
      local u = mn(1, (age - 12) / 5)
      local by = clamp(lerp(ground - 16, ground - 10.2, u), min_sky + 8, ground - 9.5)
      local quiv = u >= 1 and (sin(fr * 1.9) * 0.16) or 0
      draw_dart(bx, by, dir, -pi * 0.5 + quiv, 0, 0.85, 2, false, min_sky, ground)
      if u >= 1 then
        D.span(ground - 1, bx - 3, bx + 3)
        if age <= 20 then
          D.span(ground - 2, bx - 6, bx - 5); D.span(ground - 2, bx + 5, bx + 6)
        end
      end
    else
      local b = age < 32 and abs(sin((age - 26) * 0.6)) * 2.0 or 0
      draw_waste_ball(bx, ground - 4.2 - b, ground, cols, 5, fr, min_sky, true)
    end
    return
  end

  -- 4. Wile E. Coyote wall splat (accordion-squashed flat against stage edge)
  if P.mood == "bonk" then
    local wdir = cx >= cols * 0.5 and 1 or -1
    local wall_x = wdir > 0 and (cols - 12) or 12
    local bx, by, sx_scale, face_use = cx, clamp(ground - 13, min_sky + 6, ground - 7), 1.0, 0
    if age < 10 then
      bx = lerp(cx, wall_x - wdir * 6, age / 10)
    elseif age < 26 then
      bx = wall_x - wdir * 5.2
      by = clamp(ground - 13 + mx(0, (age - 14) * 0.55), min_sky + 6, ground - 4.5)
      sx_scale = 0.55
      face_use = 2
      -- Invisible wall impact sparks + accordion crinkle lines
      D.line(wall_x, mx(min_sky + 1, by - 4), wall_x, mn(ground - 1, by + 4), 0)
      if age <= 15 then
        D.span(mx(min_sky + 1, by - 5), wall_x - wdir * 3, wall_x - wdir * 2)
        D.span(mn(ground - 2, by + 5), wall_x - wdir * 3, wall_x - wdir * 2)
      end
    else
      local u = mn(1, (age - 26) / 14)
      bx = lerp(wall_x - wdir * 6, cx, u)
      by = clamp(ground - 8 - u * 4, min_sky + 6, ground - 5)
      face_use = 5
    end
    draw_dart(bx, by, wdir, 0, 0, sx_scale, face_use, false, min_sky, ground)
    return
  end

  -- 5. Active flight, loop-de-loop, barrel roll, airmail banner, or paperclipped landing
  local tw = P.twirl or 0
  local twirling = tw > 0 and land_t < 0.3
  local loop_dx, loop_dy = 0, 0
  if twirling then
    local th = tw * 2 * pi
    loop_dx = dir * sin(th) * 8.5
    loop_dy = -(1 - cos(th)) * (opts.no_sky and 3.0 or 4.5)
  end

  local max_up = twirling and 10.6 or 6.2
  local min_by = mn(ground - 3.6, min_sky + max_up)
  local hover = (land_t > 0.5 or twirling) and 0 or (sin(fr * 0.18) * 1.1 * (1 - land_t))
  local boost = P.mood == "soar" and 2.2 or P.mood == "swoop" and -2.8 or 0
  local fly_y = clamp(ground - 11.0 - lift * 0.65 - boost + hover, min_by, mx(min_by, ground - 6.0))
  local by = clamp(lerp(fly_y, ground - 3.4, land_t) + loop_dy, min_by, ground - 3.2)
  local fly_bx = clamp(cx + P.lean * 2.5 + P.vx * 1.2 + loop_dx, 14, cols - 14)
  local bx = land_t >= 1 and rd(clamp(cx, 14, cols - 14)) or lerp(fly_bx, clamp(cx, 14, cols - 14), land_t)

  local sw = mx(2, rd(6.2 - (ground - by) * 0.16))
  D.span(ground - 1, bx - sw, bx + sw)

  if land_t < 0.4 then
    for i = 1, 6 do
      local slot = trail[i]
      if slot.ok then
        D.span(clamp(slot.y, min_sky + 1, ground - 2), clamp(slot.x, 4, cols - 4))
      end
    end
  end

  -- Fluttering hole-punch confetti pixels
  if land_t < 0.5 then
    for i = 1, 5 do
      local c = confetti[i]
      if c.life > 0 then
        local cy = clamp(c.y, min_sky + 1, ground - 2)
        D.span(cy, clamp(c.x, 4, cols - 4))
      end
    end
  end

  local ang
  if twirling then
    ang = tw * 2 * pi
  elseif P.mood == "stall" or P.mood == "alert" then
    ang = 0.46 + sin(fr * 0.8) * 0.10
  elseif P.mood == "airmail" or P.mood == "hurry" or P.mood == "panic" then
    ang = -0.05
  else
    local base_p = clamp(P.vy * 0.22 + P.head * 0.06 - P.lean * 0.12
      + (P.mood == "soar" and 0.16 or P.mood == "swoop" and -0.16 or 0), -0.36, 0.42)
    ang = lerp(base_p, 0.05, land_t)
  end

  local bk = land_t > 0.85 and 0
    or clamp((P.bank or 0) * 0.85 + sin(roll_ph) * 0.95 + sin(fr * 0.15) * 0.14 * (1 - land_t), -1, 1)
  local nx, ny, wux, wuy, sx, sy, wlx, wly =
    draw_dart(bx, by, dir, ang, bk, 1.0, twirling and 1 or P.face, sad_droop, min_sky, ground)

  if land_t > 0.75 then
    draw_paperclip(bx, by, min_sky)
  end

  if asleep then
    local zy = mx(min_sky + 1, by - 7 - (land_t > 0.85 and 0 or (fr // 4) % 4))
    D.bits(clamp(bx + 7, 4, cols - 5), zy, 3, 3, 0x1D7)
  elseif P.face == 6 then
    D.bits(clamp(bx + dir * 2, 4, cols - 5), mx(min_sky + 1, by - 8), 3, 3, 0x17A)
  end

  if P.mood == "airmail" or P.mood == "hurry" or P.mood == "panic" then
    -- Fluttering [!] courier banner towed behind tail + wingtip speed streaks
    local b1x = clamp(sx - dir * 3, 12, cols - 12)
    local b2x = clamp(sx - dir * 11, 4, cols - 4)
    local by0 = clamp(sy + sin(fr * 0.65) * 1.1, min_sky + 2, ground - 4)
    D.line(sx, sy, b1x, by0, 0)
    local lx, rx = mn(b1x, b2x), mx(b1x, b2x)
    D.rect(lx, by0 - 2, rx, by0 + 2)
    D.rect(lx + 1, by0 - 1, rx - 1, by0 + 1, "0")
    local mx_b = rd((lx + rx) * 0.5)
    D.span(by0 - 1, mx_b, mx_b); D.span(by0 + 1, mx_b, mx_b)
    D.span(clamp(wuy, min_sky + 1, ground - 2), clamp(wux - dir * 5, 3, cols - 3), clamp(wux - dir * 2, 3, cols - 3))
    if fr % 4 < 3 then
      D.span(clamp(wly, min_sky + 1, ground - 2), clamp(wlx - dir * 5, 3, cols - 3), clamp(wlx - dir * 2, 3, cols - 3))
    end
  elseif P.mood == "stall" or P.mood == "alert" or P.face == 2 then
    if fr % 4 < 3 then
      local ax = clamp(nx + dir * 4, 4, cols - 4)
      local ay = mx(min_sky + 4, ny - 2)
      D.line(ax, ay - 3, ax, ay - 1, 0)
      D.span(ay + 1, ax, ax)
    end
  elseif (P.mood == "barrel" or P.mood == "cheer") and fr % 4 < 3 then
    local spx = clamp(sx - dir * 4, 4, cols - 4)
    local spy = mx(min_sky + 2, sy - 2)
    D.span(spy, spx - 1, spx + 1)
    D.line(spx, spy - 1, spx, spy + 1, 0)
  end
end

local function draw_into(grid, opts)
  opts = opts or {}
  local cols = opts.cols or (grid[1] and #grid[1]) or 100
  local rows = #grid
  local ground = opts.ground or (rows - 6)
  D.load(grid)
  draw_rig({cols = cols, ground = ground, no_floor = opts.no_floor, no_sky = opts.no_sky, no_props = opts.no_props})
  R.draw_prop(ground)
  D.store(grid)
  return grid
end

local function draw(opts)
  opts = opts or {}
  local cols, scale, x0, y0 = opts.cols or 100, opts.scale or 4, opts.x or 0, opts.y or 24
  local rows = opts.rows or mn(60, (H.height - y0 - 20) // scale)
  local ground = opts.ground or (rows - 6)
  D.begin(cols, rows)
  draw_rig({cols = cols, ground = ground, no_floor = opts.no_floor, no_sky = opts.no_sky, no_props = opts.no_props})
  if opts.direct and D.direct then
    return {type = "grid", x = x0, y = y0, cols = cols, rows = rows, scale = scale, draw_buf = true}
  end
  return {type = "grid", x = x0, y = y0, cols = cols, rows = rows, scale = scale, cells = D.cells()}
end

local function cap() return R.caption(CAPS[P.mood] or CAPS.idle) end

return {
  name = "Glider",
  interval = 100,
  step = step,
  draw = draw,
  draw_into = draw_into,
  draw_rig = draw_rig,
  set_mood = function(m, txt) P.mood = (m == "lively" and "idle") or m or "idle"; R.set_mood(m, txt) end,
  anchor = function() return {x = rd(P.x)} end,
  caption = cap,
  render = function(e)
    step(e)
    return {
      draw({direct = true}),
      {text = "GLIDER", x = 8, y = 2},
      {text = cap(), x = 110, y = 2, width = H.width - 118, align = "right"},
    }
  end,
}
