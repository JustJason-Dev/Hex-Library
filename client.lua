local ped, opened, pending, libraryBlip
local requests, serial = {}, 0
local function request(action,cb,data)
 serial=serial+1
 local id=serial
 requests[id]=cb
 TriggerServerEvent('hexlibrary:request:'..action,id,data)
 SetTimeout(15000,function()
  local fn=requests[id]
  if fn then requests[id]=nil fn({error='Library request timed out.'}) end
 end)
end
RegisterNetEvent('hexlibrary:response',function(id,data)
 local cb=requests[id]
 if cb then requests[id]=nil cb(data) end
end)
local function browse()
 if opened or pending then return end
 pending=true
 request('list',function(data)
  pending=false
  if not data or data.error then return end
  opened=true SetNuiFocus(true,true) SendNUIMessage({action='open',data=data})
 end)
end
CreateThread(function()
 local settings = Config.Blip
 if settings and settings.enabled then
  local c = Config.Ped.coords
  libraryBlip = AddBlipForCoord(c.x,c.y,c.z)
  SetBlipSprite(libraryBlip,settings.sprite)
  SetBlipColour(libraryBlip,settings.color)
  SetBlipScale(libraryBlip,settings.scale)
  SetBlipAsShortRange(libraryBlip,settings.shortRange)
  BeginTextCommandSetBlipName('STRING')
  AddTextComponentString(settings.label)
  EndTextCommandSetBlipName(libraryBlip)
 end
 local hash = joaat(Config.Ped.model)
 if not IsModelInCdimage(hash) or not IsModelAPed(hash) then return end
 RequestModel(hash)
 local deadline = GetGameTimer()+10000
 while not HasModelLoaded(hash) do Wait(50) if GetGameTimer()>deadline then return end end
 local c = Config.Ped.coords
 ped = CreatePed(4,hash,c.x,c.y,c.z,c.w,false,false)
 SetEntityInvincible(ped,true) FreezeEntityPosition(ped,true) SetBlockingOfNonTemporaryEvents(ped,true)
 TaskStartScenarioInPlace(ped,Config.Ped.scenario,0,true)
 SetModelAsNoLongerNeeded(hash)
 local target=Config.Target
 if target=='ox_target' then
  exports.ox_target:addLocalEntity(ped,{{name='hex_library',label='Browse library',icon='fa-solid fa-book',distance=Config.Distance,onSelect=browse}})
 elseif target=='qb-target' or target=='qtarget' then
  exports[target]:AddTargetEntity(ped,{options={{label='Browse library',icon='fas fa-book',action=browse}},distance=Config.Distance})
 elseif target=='native' then
  while DoesEntityExist(ped) do
   local near=#(GetEntityCoords(PlayerPedId())-GetEntityCoords(ped))<=Config.Distance
   if near and not opened then
    BeginTextCommandDisplayHelp('STRING') AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to browse library') EndTextCommandDisplayHelp(0,false,true,-1)
    if IsControlJustReleased(0,38) then browse() end
   end
   Wait(near and 0 or 500)
  end
 else print('[hex-library] Unknown targeting configuration') end
end)
local function close() opened=false SetNuiFocus(false,false) SendNUIMessage({action='close'}) end
RegisterNUICallback('close',function(_,cb) close() cb({ok=true}) end)
for _,action in ipairs({'list','read','submit','delete'}) do
 RegisterNUICallback(action,function(data,cb)
 if not opened then cb({error='Library closed'}) return end
 request(action,cb,data)
 end)
end
RegisterNetEvent('QBCore:Client:OnPlayerUnload',close)
RegisterNetEvent('esx:onPlayerLogout',close)
RegisterNetEvent('ox:playerLogout',close)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then close() if libraryBlip then RemoveBlip(libraryBlip) libraryBlip=nil end if ped then if Config.Target=='ox_target' and GetResourceState('ox_target')=='started' then exports.ox_target:removeLocalEntity(ped,'hex_library') elseif (Config.Target=='qb-target' or Config.Target=='qtarget') and GetResourceState(Config.Target)=='started' then exports[Config.Target]:RemoveTargetEntity(ped,'Browse library') end DeleteEntity(ped) end end end)
