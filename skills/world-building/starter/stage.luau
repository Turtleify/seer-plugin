-- LOCAL TEST VERSION, for one Studio only. For a real game use Place.client.luau. It loads pictures and models that do not ship (Ring.rbxmx, rockK_c.png, Kit_Tree1C.png ..).
-- WORKED EXAMPLE: how the island in island.json was put together in a Studio playtest. Read it for the order and the settings, then write your own.
-- Order on the client: sea, ground, air, inland, water, plants, wind, sound, steps. On the server: server().
-- rbxasset://textures/vfxpreview/.. are test copies on one computer: use your uploaded pictures. 4000,0,0 is where this island stood. Sound numbers are free Creator Store recordings.
local S={}
local AT=Vector3.new(4000,0,0)
function S.boulder(f,s) return f*CFrame.new(0,-2*s,0) end -- a third of it in the ground
function S.cliff(f,s) return f*CFrame.new(0,-8*s,-4*s) end -- down and back into the slope
function S.server(id)
 local p=game:GetObjects("rbxasset://textures/vfxpreview/Ring.rbxmx")[1] p.Parent=game.ServerStorage
 local c=game.Players:GetPlayers()[1].Character local was=c:GetPivot().Position c.HumanoidRootPart.Anchored=true c:PivotTo(CFrame.new(was.X,420,was.Z))
 local E=Enum.Material local v={}
 for n,b in {G=E.Grass,GD=E.LeafyGrass,R=E.Rock,RD=E.Slate,SC=E.Limestone,P=E.Ground,S=E.Sand} do local m=Instance.new("MaterialVariant") m.Name=n m.BaseMaterial=b m.StudsPerTile=({G=22,GD=22,R=46,RD=46,SC=20,P=20,S=26})[n] m.Parent=game.MaterialService end
 v={grass="G",grass_dry="G",grass_deep="GD",rock="R",rock_dark="RD",scree="SC",path="P",sand="S",sand_wet="S"}
 local place=require(p.Build)(AT,{variants=v}) local T=workspace.Terrain
 local V=Vector3.new local _,made=place.solid({Tree=function(f,s) return CFrame.new(f.Position)*CFrame.new(0,7*s,0)*CFrame.Angles(0,0,math.pi/2),V(15*s,2.2*s,2.2*s),Enum.PartType.Cylinder end,Palm=function(f,s) return CFrame.new(f.Position)*CFrame.new(0,6*s,0)*CFrame.Angles(0,0,math.pi/2),V(13*s,1.9*s,1.9*s),Enum.PartType.Cylinder end})
 local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={T} rp.IgnoreWater=true
 local home=(was-AT)*Vector3.new(1,0,1) if home.Magnitude>330 then home=Vector3.new(-20,0,78) end local h=workspace:Raycast(AT+home+Vector3.new(0,250,0),Vector3.new(0,-400,0),rp)
 c:PivotTo(CFrame.new(h.Position+Vector3.new(0,4,0))) c.HumanoidRootPart.Anchored=false
 return "built, solid "..made
end
function S.clean()
 local pg=game.Players.LocalPlayer for _,n in {"SeerRunning","SeerMenu"} do local x=pg.PlayerScripts:FindFirstChild(n) if x then x.Enabled=false x:Destroy() end end for _,g in pg.PlayerGui:GetChildren() do g:Destroy() end
 for _,n in {"SeerFX","SeerTest"} do local x=workspace:FindFirstChild(n) if x then x:Destroy() end end
 workspace:SetAttribute("LightDo","Daylight") task.wait(1)
end
function S.sea(options)
 local data=require(game:GetObjects("rbxasset://textures/vfxpreview/Ring.rbxmx")[1].Build)(AT,{only="data"})
 local T=workspace.Terrain T.WaterWaveSize=.06 T.WaterWaveSpeed=14 T.WaterReflectance=.35 T.WaterTransparency=.35 T.WaterColor=Color3.fromRGB(62,122,126)
 options.ground=data options.level=0 options.foam=options.foam or "rbxasset://textures/vfxpreview/ground/foam" options.puff="rbxasset://textures/vfxpreview/ground/puff_c.png" options.ripples=options.ripples or "rbxasset://textures/vfxpreview/ground/ripples"
 local ok,s=xpcall(function() return require(script.Parent.Ocean).start(options) end,debug.traceback) if not ok then return s end
 _G.sea=s _G.data=data task.wait(1.5) s.cost() local n=0 local c=game:GetService("RunService").PreRender:Connect(function() n+=1 end) task.wait(2) c:Disconnect() return string.format("%.1f ms, %d fps",s.cost(),n/2)
end
function S.inland()
 local G="rbxasset://textures/vfxpreview/ground/" local ok,s=xpcall(function() return require(script.Parent.Inland).start({ground=_G.data,foam=_G.foam or G.."foam",ripples=_G.ripples or G.."ripplesH",calm=G.."calm",puff=G.."puff_c.png",ring=G.."ring_c.png",sea=_G.sea}) end,debug.traceback) if not ok then return s end
 _G.inland=s local o={} for _,b in s.bodies do table.insert(o,b.kind.." "..tostring(b.at or b.rows[1].p)..(b.waves and string.format(" waves %.2f",b.waves) or "")) end return table.concat(o,"; ")
end
function S.wind(speed)
 _G.wind=require(script.Parent.Wind).start({layers=_G.layers,speed=speed or 11,turn=25,puff="rbxasset://textures/vfxpreview/ground/puff_c.png",leafy=function(p) return p.Y>14 end}) return "wind on"
end
function S.steps()
 local s=require(script.Parent.Steps).start({puff="rbxasset://textures/vfxpreview/ground/puff_c.png",water=_G.water,sea=0,names={Bridge="wood",Wreck="wood",Stump="wood",Tree="wood",Palm="wood",Boulder="stone",Cliff="stone"}}) _G.steps=s return "steps on"
end
function S.ground(id) -- own textures on the terrain without uploading: bake each picture first
 local A=game:GetService("AssetService") local got={}
 for n,t in {R="rock",RD="strata",G="grass",GD="grass",S="sand",P="soil",SC="soil"} do local m=game.MaterialService:WaitForChild(n) if m.ColorMapContent.SourceType==Enum.ContentSourceType.Opaque and m:GetAttribute('Done') then continue end m:SetAttribute('Done',true)
  for p,k in {ColorMapContent="_c",NormalMapContent="_n",RoughnessMapContent="_r"} do
   if not got[t..k] then local im=A:CreateEditableImageAsync(Content.fromUri("rbxasset://textures/vfxpreview/ground/"..t..(t=="sand" and "M" or "K")..k..".png")) local r,c=A:CreateDataModelContentAsync(Content.fromObject(im)) im:Destroy() if r~=Enum.CreateContentResult.Success then return r.Name end got[t..k]=c end
   m[p]=got[t..k] end end
 for i,p in _G.data and _G.data.info.paint or {} do local V={grass="G",grass_dry="G",grass_deep="GD",rock="R",rock_dark="RD",scree="SC",path="P",sand="S",sand_wet="S"} workspace.Terrain:SetMaterialSlot(22+i,Enum.Material[p.base],V[p.name],Color3.fromRGB(p.color[1],p.color[2],p.color[3])) end return "textures on"
end
function S.air() -- clear morning, sun low over the sea: it lights both beaches and the forest (counted with rays; the old late sun left the beaches in shade)
 local L=game.Lighting for _,n in {"CinematicGrade","SeerGrade","SeerFlip","SeerBloom","DepthOfField"} do local x=L:FindFirstChild(n) if x then x.Enabled=false end end
 L.Brightness=3.1 L.ClockTime=9 L.GeographicLatitude=65 L.ExposureCompensation=.12 L.Ambient=Color3.fromRGB(66,64,66) L.OutdoorAmbient=Color3.fromRGB(114,110,112) L.EnvironmentDiffuseScale=.7 L.EnvironmentSpecularScale=1 L.ShadowSoftness=1
 local sky=L:FindFirstChildOfClass("Sky") if sky then sky.SunAngularSize=9 end
 local a=L.Atmosphere a.Density=.3 a.Offset=.12 a.Haze=1.6 a.Glare=.35 a.Color=Color3.fromRGB(206,214,222) a.Decay=Color3.fromRGB(150,184,216)
 local g=L:FindFirstChild('SeerPlace') or Instance.new('ColorCorrectionEffect') g.Name='SeerPlace' g.Saturation=-.1 g.Contrast=.04 g.TintColor=Color3.fromRGB(255,250,242) g.Parent=L
 local c=workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds") c.Cover=.52 c.Density=.18 c.Color=Color3.fromRGB(255,240,226) c.Parent=workspace.Terrain
end
function S.plants(kitAt)
 if _G.kit then for _,x in _G.kit:GetDescendants() do if x:IsA('SurfaceAppearance') then x:Destroy() end end _G.kit:Destroy() _G.kit=nil task.wait(4) end
 local kit=game:GetObjects(kitAt)[1] kit:SetAttribute("Fidelity","Automatic") for k,v in {Boulder="Hull",Stump="Hull",Cliff="PreciseConvexDecomposition",Bridge="PreciseConvexDecomposition",Wreck="PreciseConvexDecomposition"} do kit:SetAttribute("Solid_"..k,v) end local m=require(kit.Build)() local A=game:GetService("AssetService")
 local function card(n) -- two crossed pictures of the tree, 40 studs wide
  local im=A:CreateEditableImageAsync(Content.fromUri("rbxasset://textures/vfxpreview/ground/Kit_"..n.."C.png")) local c=Content.fromObject(im) -- the picture stays alive: this kind of surface refuses a baked one
  local e for _=1,60 do e=A:CreateEditableMesh() if e then break end task.wait(.5) end local up=e:AddNormal(Vector3.new(0,.8,.6).Unit)
  for _,q in {{Vector3.xAxis,Vector3.zAxis},{Vector3.zAxis,Vector3.xAxis}} do local v,u={},{} for k,t in {{-1,0},{1,0},{1,1},{-1,1}} do v[k]=e:AddVertex(q[1]*t[1]*20+Vector3.new(0,t[2]*40-20,0)) u[k]=e:AddUV(Vector2.new((t[1]+1)/2,1-t[2])) end
   for _,t in {{1,2,3},{1,3,4},{3,2,1},{4,3,1}} do local f=e:AddTriangle(v[t[1]],v[t[2]],v[t[3]]) e:SetFaceUVs(f,{u[t[1]],u[t[2]],u[t[3]]}) e:SetFaceNormals(f,{up,up,up}) end end
  local rr,mc=A:CreateDataModelContentAsync(Content.fromObject(e)) e:Destroy() local p=A:CreateMeshPartAsync(mc) p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
  local s=A:CreateSurfaceAppearanceAsync({ColorMap=c}) s.AlphaMode=Enum.AlphaMode.Transparency s.Parent=p p.Transparency=0 p.PivotOffset=CFrame.new(0,-18,0) return p end
 for _,p in m:GetChildren() do local n=p.Name:match('^(.-)Leaves%d$') if n then p.DoubleSided=true p.Parent=m[n] end end
 local T={m.Tree1,m.Tree2,m.Tree3} local Q={m.Tree1Simple,m.Tree2Simple,m.Tree3Simple} local C={card("Tree1"),card("Tree2"),card("Tree3")}
 for _,p in m:GetChildren() do if p.Name:find("Tuft") or p.Name:find("Flower") then p.CastShadow=false end if p.Name:find('Tuft') or p.Name:find('Flower') or p.Name:find('Tree') or p.Name:find('Palm') or p.Name:find('Bush') or p.Name=='Reed' or p.Name=='Lily' then p.DoubleSided=true end end
 local L=require(script.Parent.Layers).start({Palm={{420,{m.Palm1,m.Palm2}},{2200,{card("Palm1"),card("Palm2")}}},Cliff={{2200,{m.Cliff1,m.Cliff2,m.Cliff3}}},Tree={{150,T},{420,Q},{2200,C}},Bush={{420,{m.Bush1,m.Bush2}}},Boulder={{1400,{m.Boulder1,m.Boulder2,m.Boulder3}}},Stump={{420,{m.Stump}}},Reed={{260,{m.Reed}}},Lily={{260,{m.Lily}}},Stones={{240,{m.Stones1,m.Stones2}}},Tuft={{170,{m.Tuft1,m.Tuft2}}},Flower={{190,{m.Flower1,m.Flower2,m.Flower3}}}})
 do local x=game.MaterialService:FindFirstChild('RS') if x then x:Destroy() end local v=game.MaterialService.R:Clone() v.Name='RS' v.StudsPerTile=20 for p,k in {ColorMapContent='_c',NormalMapContent='_n',RoughnessMapContent='_r'} do local im=A:CreateEditableImageAsync(Content.fromUri('rbxasset://textures/vfxpreview/ground/stoneB'..k..'.png')) local ok,c=A:CreateDataModelContentAsync(Content.fromObject(im)) im:Destroy() if ok==Enum.CreateContentResult.Success then v[p]=c end end v.Parent=game.MaterialService end -- loose rocks: same colours as the cliff, chipped up close (a material on a mesh goes by StudsPerTile, not by the mesh's own mapping)
 for _,p in m:GetChildren() do if p.Name:find('Boulder') then p.Color=Color3.new(.8,.76,.8) end if p.Name:find('Cliff') or p.Name:find('Boulder') or p.Name:find('Stones') then local a=p:FindFirstChildOfClass('SurfaceAppearance') if a then a:Destroy() end p.Material=Enum.Material.Rock p.MaterialVariant='RS' end end
 local low=RaycastParams.new() low.FilterType=Enum.RaycastFilterType.Include low.FilterDescendantsInstances={workspace.Terrain} low.IgnoreWater=true
 local rng=Random.new(3) _G.data.scatter(function(kind,at,size,_,number) if kind=="Tree" then at=CFrame.new(at.Position)*CFrame.Angles(0,rng:NextNumber(-1.2,1.2),0) elseif kind=="Boulder" or kind=="Stones" then at=S.boulder(at,size) elseif kind=="Cliff" then at=S.cliff(at,size) end
  if kind=='Boulder' and at.Y<9 then for k=1,5 do local t=number*2+k*1.26 local h=workspace:Raycast(at.Position+Vector3.new(math.cos(t)*size*(3.2+k%2),14,math.sin(t)*size*(3.2+k%3*.5)),Vector3.new(0,-30,0),low) if h and h.Position.Y>1.5 then L.add('Stones',CFrame.new(h.Position-Vector3.new(0,.12,0))*CFrame.Angles(0,t*3,0),.35+k%3*.16,Color3.new(.8,.77,.8),number+k) end end end -- chips round its foot
  local v=rng:NextNumber(.86,1) if kind=='Boulder' or kind=='Cliff' or kind=='Stones' then L.add(kind,at,size,Color3.new(v*.84,v*.8,v*.84),number) return end L.add(kind,at,size,if kind=='Tree' or kind=='Bush' or kind=='Palm' then Color3.new(math.min(1,v*rng:NextNumber(.84,1.12)),v*rng:NextNumber(.9,1),v*rng:NextNumber(.72,.95)) else Color3.new(v,v*rng:NextNumber(.96,1),v*rng:NextNumber(.9,1)),number) end)
 for _,b in _G.inland.bodies do if b.dress then b.dress(function(k,at,size) L.add(k,at,size) end) end end
 local function pick(list,at) return function(f,s,n) return at(f,s),list[(n-1)%#list+1] end end
 local _,solid=_G.data.solid({Boulder=pick({m.Boulder1,m.Boulder2,m.Boulder3},S.boulder),Cliff=pick({m.Cliff1,m.Cliff2,m.Cliff3},S.cliff),Stump=pick({m.Stump},function(f) return f end)})
 local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain} rp.IgnoreWater=true
 local function put(name,x,z,turn,lift,tilt) local p=m[name]:Clone() local h=workspace:Raycast(Vector3.new(4000+x,300,z),Vector3.new(0,-500,0),rp) p:PivotTo(CFrame.new(h.Position+Vector3.new(0,lift,0))*CFrame.Angles(0,math.rad(turn),math.rad(tilt or 0))) p.CanCollide=true p.CanQuery=true p.Parent=L.folder return h.Position end
 local a=workspace:Raycast(Vector3.new(4000-60,300,-118),Vector3.new(0,-500,0),rp).Position local b=workspace:Raycast(Vector3.new(4000-24,300,-116),Vector3.new(0,-500,0),rp).Position
 local br=m.Bridge:Clone() br:PivotTo(CFrame.lookAt((a+b)/2+Vector3.new(0,math.abs(a.Y-b.Y)*.1-.4,0),b)*CFrame.Angles(0,math.pi/2,0)) br.CanCollide=true br.CanQuery=true br.Parent=L.folder
 local wall=RaycastParams.new() wall.FilterType=Enum.RaycastFilterType.Include local bodies={} for _,f in workspace:GetChildren() do if f.Name:find('Solid$') then table.insert(bodies,f) end end wall.FilterDescendantsInstances=bodies local far
 for _,b in _G.inland.bodies do if b.kind=='lake' then local r=Random.new(5) for k=1,48 do local a=k*.131 local v=Vector3.new(math.cos(a),0,math.sin(a)) local h=workspace:Raycast(b.at+Vector3.new(0,.6,0),v*b.rim(v.X,v.Z),wall) if h and h.Instance.Name=='Cliff' and not (far and (far-h.Position).Magnitude<3.5) then far=h.Position
  local q=m['Boulder'..(k%3+1)]:Clone() local z=r:NextNumber(.8,1.7) q.Size*=z q.PivotOffset=CFrame.new(q.PivotOffset.Position*z)*q.PivotOffset.Rotation q:PivotTo(CFrame.new(h.Position-Vector3.new(0,.6+r:NextNumber(.1,1.5)*z,0))*CFrame.Angles(r:NextNumber(-.3,.3),k*2.2,r:NextNumber(-.3,.3))) q.CanCollide=true q.CanQuery=true q.Parent=L.folder end end end end -- fallen blocks where a wall stands in a lake, so it never meets the water in one straight line
 local set=0 for _,b in _G.inland.bodies do for _,f in b.falls or {} do local r=Random.new(math.floor(f.drop*10)) -- rocks that hold and split each fall: they are solid
  for _,q in {{f.lip,-.56,1.1},{f.lip,.58,1.25},{f.lip,r:NextNumber(-.2,.2),.55},{f.foot,-.62,1.3},{f.foot,.6,1.05},{f.foot,r:NextNumber(-.3,.3),.7}} do set+=1 local p=m['Boulder'..(set%3+1)]:Clone() local s=q[3]*math.clamp(.7+f.drop/40,.8,1.3) p.Size*=s p.PivotOffset=CFrame.new(p.PivotOffset.Position*s)*p.PivotOffset.Rotation local w=q[1]+f.side*q[2]*b.width local h=workspace:Raycast(w+Vector3.new(0,9,0),Vector3.new(0,-40,0),rp) if not h then continue end p:PivotTo(CFrame.new(w.X,math.min(h.Position.Y,q[1].Y+1.5)-1.4*s,w.Z)*CFrame.Angles(0,set*2.3,0)) p.CanCollide=true p.CanQuery=true p.Parent=L.folder end end end
 local w=put("Wreck",-45,140,62,-.6,7) _G.kit=m _G.layers=L task.wait(2) local c,live,made=L.look() return "solid "..solid.." "..game:GetService("HttpService"):JSONEncode(c).." live "..live.." made "..made.." wreck "..tostring(w).." bridge "..tostring(a)..tostring(b)
end
function S.sound() local V=Vector3.new
 _G.air=require(script.Parent.Ambience).start({ground=_G.data,sea=_G.sea,bodies=_G.inland.bodies,wind=_G.wind,roosts={AT+V(190,100,250),AT+V(-330,90,-250),AT+V(200,190,70)},sounds={surf=9126201834,wave=9120613130,crash=9120611182,wind=9125742262,leaves=9116258071,stream=9119646356,fall=9120550276,lap=9120572579,birds=9112870623}})
 return "sound on"
end
function S.water()
 for x=-2,1 do for z=-2,1 do workspace.Terrain:ReplaceMaterial(Region3.new(AT+Vector3.new(x*256,-64,z*256),AT+Vector3.new(x*256+256,-8,z*256+256)):ExpandToGrid(4),4,Enum.Material.Water,Enum.Material.Air) end task.wait() end
 local W=require(script.Parent.Water).start({sea=_G.sea,bodies=_G.inland.bodies,puff="rbxasset://textures/vfxpreview/ground/puff_c.png",ring="rbxasset://textures/vfxpreview/ground/ring_c.png"}) _G.water=W
 local f=workspace:FindFirstChild("SeerFloat") or Instance.new("Folder") f.Name="SeerFloat" f.Parent=workspace f:ClearAllChildren()
 for i,p in {{45,150},{62,172},{20,176},{84,140}} do local b=Instance.new("Part") b.Size=if i%2==0 then Vector3.new(4,4,4) else Vector3.new(5,3.4,3.4) b.Material=Enum.Material.WoodPlanks b.Color=Color3.fromRGB(122,96,70) if i%2==1 then b.Shape=Enum.PartType.Cylinder end b.CustomPhysicalProperties=PhysicalProperties.new(.3,.4,.2) b.Position=AT+Vector3.new(p[1],8,p[2]) b.Parent=f for _,x in {-.34,.34} do local h=Instance.new('Part') h.Massless=true h.CanCollide=false h.Material=Enum.Material.Metal h.Color=Color3.fromRGB(70,62,58) h.Shape=b.Shape h.Size=Vector3.new(.35,b.Size.Y+.12,b.Size.Z+.12) h.CFrame=b.CFrame*CFrame.new(b.Size.X*x,0,0) h.Parent=b local w=Instance.new('WeldConstraint') w.Part0=b w.Part1=h w.Parent=h end W.float(b,-b.Size.Y*.22) end
 return "water on"
end
return S
