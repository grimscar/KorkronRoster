local ADDON_NAME, KR = ...

local Prices = {}
KR.Prices = Prices

local vendorOf = {}
for _, m in ipairs(KR.ConsumableData.materials) do vendorOf[m.id] = m.vendor end

local function Auctions()
    local auctionator = _G.Auctionator
    return auctionator and auctionator.API and auctionator.API.v1
end

function Prices.HaveAuctions()
    return Auctions() ~= nil
end

function Prices.Of(id)
    if vendorOf[id] then return vendorOf[id], "vendor" end
    local api = Auctions()
    local price = api and api.GetAuctionPriceByItemID(ADDON_NAME, id)
    if price then return price, "auction", api.GetAuctionAgeByItemID(ADDON_NAME, id) end
    return nil
end

function Prices.Craft(id)
    local materials = KR.Consumables.MaterialsForOne(id)
    if not materials then return nil end
    local cost, missing = 0, 0
    for item, n in pairs(materials) do
        local price = Prices.Of(item)
        if price then cost = cost + n * price else missing = missing + 1 end
    end
    return cost, missing, materials
end

local function AddShort(total, id, short)
    if short <= 0 then return end
    total.count = total.count + 1
    local price = Prices.Of(id)
    if price then
        total.cost = total.cost + short * price
    else
        total.missing = total.missing + 1
    end
end

function Prices.Totals(plan)
    local buy, materials = { count = 0, cost = 0, missing = 0 }, { count = 0, cost = 0, missing = 0 }
    for id, p in pairs(plan.consumables) do AddShort(buy, id, p.short) end
    for id, p in pairs(plan.materials) do AddShort(materials, id, p.short) end
    for id, p in pairs(plan.parts) do
        if p.buy then AddShort(materials, id, p.short) end
    end
    return buy, materials
end

KR:RegisterEvent("PLAYER_LOGIN", function()
    local api = Auctions()
    if not (api and api.RegisterForDBUpdate) then return end
    api.RegisterForDBUpdate(ADDON_NAME, function()
        KR:Throttle("auctionPrices", 1, function() KR:Fire("DATA_UPDATED") end)
    end)
end)
