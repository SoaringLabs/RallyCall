-- Optional local, read-only replay of our probe's anonymized SavedVariables.
local env={}
local file=assert(loadfile(assert(arg[1],"provide a trusted probe file")))
setfenv(file,env)
file()
local db=env.ForeverLFGProbeDB
local R={}
assert(loadfile("DesignSystem.lua"))("RallyCall",R)
assert(loadfile("Model.lua"))("RallyCall",R)
local cases,count=0,0
for _,log in ipairs({db.log,db.round2,db.round3}) do
    for _,snapshot in ipairs(log) do
        if snapshot.ids and #snapshot.ids==1 and snapshot.rows then
            local id=snapshot.ids[1]
            local max=({[812]=5,[1986]=5,[838]=40,[797]=5})[id]
            if snapshot.capacities then max=snapshot.capacities[id] or max end
            if type(max)~="number" then max=nil end
            local a=R.activity(id,"unknown",snapshot.category,0,max)
            local rows,seen={},{}
            local expected=0
            for i,item in ipairs(snapshot.rows) do
                if not item.error then
                    local key=tostring(item.party or i)
                    local n=item.numMembers
                    if not seen[key] and not item.isDelisted and n>=1 and (not max or n<max) then
                        expected=expected+1
                        seen[key]=true
                    end
                    rows[#rows+1]={activity=a,n=n,key=key,created=-item.age,comment="",gone=item.isDelisted}
                end
            end
            local visible=R.visible(rows,nil,"latest")
            assert(#visible==expected)
            for _,mode in ipairs({"latest","asc","desc"}) do
                local sorted=R.visible(rows,nil,mode)
                for i=2,#sorted do
                    local a,b=sorted[i-1],sorted[i]
                    if a.n==1 then assert(b.n==1) end
                    if (a.n==1)==(b.n==1) then
                        if mode=="desc" and a.n~=b.n then assert(a.n>b.n)
                        elseif mode=="asc" and a.n~=b.n then assert(a.n<b.n)
                        else assert(a.created>=b.created) end
                    end
                end
            end
            cases=cases+1
            count=count+#rows
        end
    end
end
assert(cases>0)
print("PASS saved searches",cases,"listings",count)
