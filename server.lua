local function characterId(s)
 local f=Config.Framework
 if f=='qb' then
  local p=exports['qb-core']:GetCoreObject().Functions.GetPlayer(s)
  return p and p.PlayerData.citizenid
 elseif f=='qbox' then
  local p=exports.qbx_core:GetPlayer(s)
  return p and p.PlayerData.citizenid
 elseif f=='ox' then
  local p=exports.ox_core:GetPlayer(s)
  return p and p.charId and ('ox:'..tostring(p.charId))
 elseif f=='esx' then
  local p=exports.es_extended:getSharedObject().GetPlayerFromId(s)
  return p and p.identifier and ('esx:'..p.identifier)
 end
end
local busy, last = {}, {}
local resource = GetCurrentResourceName()
local state, active, generation = {nextId=1, books={}}, 'b', 0
local function loadSlot(slot)
 local raw=LoadResourceFile(resource,'library_'..slot..'.json')
 if not raw then return nil,false end
 local ok,v=pcall(json.decode,raw)
 if ok and type(v)=='table' and type(v.generation)=='number' and type(v.nextId)=='number' and type(v.books)=='table' then return v,true end
 return nil,true
end
local a,ae=loadSlot('a') local b,be=loadSlot('b')
local unavailable=false
if a and (not b or a.generation>=b.generation) then state,active=a,'a'
elseif b then state,active=b,'b'
elseif ae or be then unavailable=true print('[hex-library] Storage unreadable; refusing writes to protect data.') end
generation=state.generation or 0
local function commit(books,nextId)
 local slot=active=='a' and 'b' or 'a'
 local candidate={generation=generation+1,nextId=nextId,books=books}
 local raw=json.encode(candidate)
 local path='library_'..slot..'.json'
 if not SaveResourceFile(resource,path,raw,#raw) or LoadResourceFile(resource,path)~=raw then return false end
 state,active,generation=candidate,slot,candidate.generation
 return true
end
local function copyBooks()
 local out={} for i,r in ipairs(state.books) do out[i]=r end return out
end
local function admin(s) return IsPlayerAceAllowed(s,Config.AdminAce) end
local function context(s)
 local id=characterId(s)
 local ped=GetPlayerPed(s)
 if not id or ped==0 then return end
 local c=Config.Ped.coords
 if #(GetEntityCoords(ped)-vector3(c.x,c.y,c.z))>Config.Distance+2 then return end
 return {citizenid=id}
end
local function validText(v,n) return type(v)=='string' and #v<=n*4 and utf8.len(v) and utf8.len(v)<=n and v:match('%S') end
local function callback(name,fn)
 RegisterNetEvent('hexlibrary:request:'..name,function(requestId,d)
 local s=source
 if type(requestId)~='number' then return end
 local function cb(result) TriggerClientEvent('hexlibrary:response',s,requestId,result) end
 if unavailable then cb({error="Library storage unavailable."}) return end
 local success,p=pcall(context,s)
 if not success then cb({error="Framework unavailable."}) return end
 if not p then cb({error='You must be near the librarian.'}) return end
 if busy[s] then cb({error='Please wait.'}) return end
 busy[s]=true
 local ok,result=pcall(fn,s,p,type(d)=='table' and d or {})
 busy[s]=nil
 if not ok then print('[hex-library] '..tostring(result)) end
 cb(ok and result or {error='Library request failed.'})
 end)
end
callback('list',function(s,p)
 local rows,count={},0
 for i=#state.books,1,-1 do
 local r=state.books[i]
 if r.owner==p.citizenid then count=count+1 end
 rows[#rows+1]={id=r.id,title=r.title,author=r.author,description=r.description or "",created_at=r.created_at,canDelete=admin(s) or r.owner==p.citizenid}
 end
 return {books=rows,count=count,maxBooks=Config.MaxBooks,maxTitle=Config.MaxTitle,maxAuthor=Config.MaxAuthor,maxDescription=Config.MaxDescription,maxCharacters=Config.MaxCharacters,maxImages=Config.MaxImages,maxImageUrlLength=Config.MaxImageUrlLength}
end)
callback('read',function(s,p,d)
 local id=tonumber(d.id) if not id then return {error='Invalid book'} end
 for _,r in ipairs(state.books) do
 if r.id==id then return {id=r.id,title=r.title,author=r.author,description=r.description or "",body=r.body,images=r.images,canDelete=admin(s) or r.owner==p.citizenid} end
 end
 return {error='Book not found'}
end)
callback('submit',function(s,p,d)
 if last[s] and os.time()-last[s]<3 then return {error='Please wait before submitting again.'} end
 last[s]=os.time()
 if not validText(d.title,Config.MaxTitle) or not validText(d.author,Config.MaxAuthor) or not validText(d.description,Config.MaxDescription) or not validText(d.body,Config.MaxCharacters) then return {error='Invalid title, author, description or story length.'} end
 if type(d.images)~='table' or #d.images>Config.MaxImages then return {error='Too many images.'} end
 local images={}
 for k,v in pairs(d.images) do
 if type(k)~='number' or k%1~=0 or k<1 or k>#d.images or type(v)~='string' or #v>Config.MaxImageUrlLength then return {error='Invalid image URL.'} end
 local host=v:match('^https://([%w%.%-]+)[/?#]') or v:match('^https://([%w%.%-]+)$')
 if not host or not host:match('%.%a[%w%-]*$') or v:find('[%s%c]') or v:find('\\',1,true) or host:lower():match('%.local$') or host:lower():match('%.localhost$') then return {error='Use a public HTTPS image URL.'} end
 images[k]=v
 end
 local count=0
 for _,r in ipairs(state.books) do if r.owner==p.citizenid then count=count+1 end end
 if count>=Config.MaxBooks then return {error='Your character has reached the book limit.'} end
 local books=copyBooks()
 books[#books+1]={id=state.nextId,owner=p.citizenid,title=d.title,author=d.author,description=d.description,body=d.body,images=images,created_at=os.date('!%Y-%m-%d %H:%M:%S')}
 if not commit(books,state.nextId+1) then return {error='Unable to save book.'} end
 return {ok=true}
end)
callback('delete',function(s,p,d)
 local id=tonumber(d.id) if not id then return {error='Invalid book'} end
 local books=copyBooks()
 for i,r in ipairs(books) do
 if r.id==id and (admin(s) or r.owner==p.citizenid) then
 table.remove(books,i)
 if not commit(books,state.nextId) then return {error='Unable to save deletion.'} end
 return {ok=true}
 end end
 return {error='Book not found or permission denied.'}
end)
AddEventHandler('playerDropped',function() last[source]=nil end)
