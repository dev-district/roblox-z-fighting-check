-- zfight_scan.luau
-- Z-fighting geometry scan for Roblox Studio (Pass 1 of z-fighting-check).
-- Run in the Studio command bar or a plugin.
-- Flags visible part faces that are coplanar (< 0.001 studs apart) or
-- near-coplanar (< 0.02 studs apart) with overlapping area.
-- MeshParts/Unions whose true faces cannot be read are reported UNVERIFIED.
-- This script only reads. It never moves, resizes, or deletes anything.

local MIN_GAP = 0.02 -- studs; faces closer than this (and overlapping) flicker
local COPLANAR = 0.001
local MIN_OVERLAP_AREA = 0.01 -- square studs; ignore hairline edge touches

local root = workspace -- change to a Model/Folder to scan one area

local parts = {}
local unverified = {}

for _, inst in ipairs(root:GetDescendants()) do
	if inst:IsA("BasePart") and inst.Transparency < 1 then
		if inst:IsA("MeshPart") or inst:IsA("UnionOperation") or (inst:IsA("Part") and inst.Shape ~= Enum.PartType.Block) or inst:FindFirstChildOfClass("SpecialMesh") then
			table.insert(unverified, inst:GetFullName())
		end
		table.insert(parts, inst)
	end
end

-- Build the 6 faces of a block-like part: center, normal, u/v axes, half extents.
local function facesOf(part)
	local cf, size = part.CFrame, part.Size
	local axes = {
		{ n = cf.RightVector, h = size.X / 2, u = cf.UpVector, uh = size.Y / 2, v = cf.LookVector, vh = size.Z / 2, name = "Right" },
		{ n = -cf.RightVector, h = size.X / 2, u = cf.UpVector, uh = size.Y / 2, v = cf.LookVector, vh = size.Z / 2, name = "Left" },
		{ n = cf.UpVector, h = size.Y / 2, u = cf.RightVector, uh = size.X / 2, v = cf.LookVector, vh = size.Z / 2, name = "Top" },
		{ n = -cf.UpVector, h = size.Y / 2, u = cf.RightVector, uh = size.X / 2, v = cf.LookVector, vh = size.Z / 2, name = "Bottom" },
		{ n = cf.LookVector, h = size.Z / 2, u = cf.RightVector, uh = size.X / 2, v = cf.UpVector, vh = size.Y / 2, name = "Back" },
		{ n = -cf.LookVector, h = size.Z / 2, u = cf.RightVector, uh = size.X / 2, v = cf.UpVector, vh = size.Y / 2, name = "Front" },
	}
	local faces = {}
	for _, a in ipairs(axes) do
		table.insert(faces, {
			part = part,
			name = a.name,
			center = cf.Position + a.n * a.h,
			normal = a.n,
			u = a.u, uh = a.uh,
			v = a.v, vh = a.vh,
		})
	end
	return faces
end

-- Overlap area of two parallel rectangles projected onto face A's u/v axes.
local function overlapArea(a, b)
	local d = b.center - a.center
	local function axisOverlap(centerOffset, aHalf, bProjHalf)
		local lo = math.max(-aHalf, centerOffset - bProjHalf)
		local hi = math.min(aHalf, centerOffset + bProjHalf)
		return math.max(0, hi - lo)
	end
	-- Project B's half extents onto A's axes (exact when faces are parallel).
	local bU = math.abs(b.u:Dot(a.u)) * b.uh + math.abs(b.v:Dot(a.u)) * b.vh
	local bV = math.abs(b.u:Dot(a.v)) * b.uh + math.abs(b.v:Dot(a.v)) * b.vh
	local ou = axisOverlap(d:Dot(a.u), a.uh, bU)
	local ov = axisOverlap(d:Dot(a.v), a.vh, bV)
	return ou * ov
end

local allFaces = {}
for _, part in ipairs(parts) do
	if part:IsA("Part") and part.Shape == Enum.PartType.Block and not part:FindFirstChildOfClass("SpecialMesh") then
		for _, f in ipairs(facesOf(part)) do
			table.insert(allFaces, f)
		end
	end
end

local flags = {}
for i = 1, #allFaces do
	local a = allFaces[i]
	for j = i + 1, #allFaces do
		local b = allFaces[j]
		if a.part ~= b.part then
			-- Broadphase: skip faces whose centers are far apart.
			local reach = math.sqrt(a.uh^2 + a.vh^2) + math.sqrt(b.uh^2 + b.vh^2) + MIN_GAP
			if (a.center - b.center).Magnitude <= reach then
				local facing = a.normal:Dot(b.normal)
				-- Same-direction faces fight for the same pixels (trim front flush
				-- with wall front, path top level with ground top). Opposite-facing
				-- contact faces are hidden inside the join and do not flicker.
				if facing > 0.999 then
					local gap = math.abs((b.center - a.center):Dot(a.normal))
					if gap < MIN_GAP then
						local area = overlapArea(a, b)
						if area > MIN_OVERLAP_AREA then
							table.insert(flags, {
								a = a.part:GetFullName() .. " [" .. a.name .. "]",
								b = b.part:GetFullName() .. " [" .. b.name .. "]",
								gap = gap,
								area = area,
								kind = gap < COPLANAR and "COPLANAR" or "NEAR-COPLANAR",
							})
						end
					end
				end
			end
		end
	end
end

print(string.format("[zfight] scanned %d visible parts, %d faces", #parts, #allFaces))
if #flags == 0 then
	print("[zfight] PASS 1 CLEAN: 0 coplanar/near-coplanar overlapping face pairs")
else
	print(string.format("[zfight] %d FLAG(S): fix every one, then re-run:", #flags))
	for _, f in ipairs(flags) do
		print(string.format("  %s gap=%.4f studs overlap=%.2f sq studs\n    A: %s\n    B: %s",
			f.kind, f.gap, f.area, f.a, f.b))
	end
end
if #unverified > 0 then
	print(string.format("[zfight] %d UNVERIFIED MeshPart/Union(s): clear via Passes 2-4 + isolated seam inspection:", #unverified))
	for _, name in ipairs(unverified) do
		print("  UNVERIFIED: " .. name)
	end
end
print("[zfight] Pass 1 is only 1 of 4. Visual sweep, distance/angle/material stress, and fix re-verify are still required (see SKILL.md).")

return { flags = flags, unverified = unverified, partsScanned = #parts }
