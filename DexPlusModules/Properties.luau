--!nonstrict
local task, coroutine, TweenInfo = task, coroutine, TweenInfo
local unpack = table.unpack or unpack
local loadstring = loadstring or load
local newproxy = newproxy or function()
	return setmetatable({}, {
		__tostring = function()
			return "userdata: 0x0"
		end,
	})
end

--[[  
	Properties App Module
	  
	The main properties interface
]]
local Main, Lib, Apps, Settings
local Explorer, Properties, ScriptViewer, Notebook
local API, RMD, env, service, plr, create, createSimple

local function initDeps(data)
    Main = data.Main
    task = Main.Tasks or task
    coroutine = Main.Coroutine or coroutine
	TweenInfo = Main.TweenInfo or TweenInfo
    Lib = data.Lib
    Apps = data.Apps
    Settings = data.Settings

    API = data.API
    RMD = data.RMD
    env = data.env
    service = data.service
    plr = data.plr
    create = data.create
    createSimple = data.createSimple
end

local function initAfterMain()
    Explorer = Apps.Explorer
    Properties = Apps.Properties
    ScriptViewer = Apps.ScriptViewer
    Notebook = Apps.Notebook
end

local function trackConn(conn)
	if Main and Main.TrackConn then
		return Main.TrackConn(conn)
	end
	return conn
end
local function main()
    local Properties = {}

    local getHiddenProperty = env and (env.gethiddenproperty or env.gethiddenprop) or gethiddenproperty or gethiddenprop
    local getHiddenProperties = env and (env.gethiddenproperties or env.getspecialinfo or env.gethiddenprops) or gethiddenproperties or getspecialinfo or gethiddenprops
    local getProperties = env and env.getproperties or getproperties
    local isScriptable = env and env.isscriptable or isscriptable
    local setHiddenProperty = env and (env.sethiddenproperty or env.sethiddenprop) or sethiddenproperty or sethiddenprop
    local hasDirectHiddenGetter = type(getHiddenProperty) == "function"
    local bulkCache = setmetatable({}, {__mode = "k"})
    local function getBulk(obj, getter)
        local now = os.clock()
        local cache = bulkCache[obj]
        if not cache then
            cache = {}
            bulkCache[obj] = cache
        end
        local rec = cache[getter]
        if rec and now - rec.at < 0.5 then return rec.value end
        local ok, value = pcall(getter, obj)
        value = ok and type(value) == "table" and value or false
        cache[getter] = {at = now, value = value}
        return value
    end

    local function findBulkPropertyValue(propertyTable, propName)
        if type(propertyTable) ~= "table" then
            return false, nil
        end

        local direct = rawget(propertyTable, propName)
        if direct ~= nil then
            if type(direct) == "table" and direct.Name == propName and direct.Value ~= nil then
                return true, direct.Value
            end
            return true, direct
        end

        for key, value in propertyTable do
            if key == propName then
                return true, value
            end
            if type(value) == "table" and value.Name == propName then
                if rawget(value, "Value") ~= nil then
                    return true, value.Value
                end
                if rawget(value, "value") ~= nil then
                    return true, value.value
                end
            end
        end

        return false, nil
    end

    if not getHiddenProperty and
        (type(getHiddenProperties) == "function" or type(getProperties) == "function") then
        getHiddenProperty = function(obj, propName)
            if type(getHiddenProperties) == "function" then
                local hidden = getBulk(obj, getHiddenProperties)
                local found, value = findBulkPropertyValue(hidden, propName)
                if found then
                    return value
                end
            end
            if type(getProperties) == "function" then
                local allProperties = getBulk(obj, getProperties)
                local found, value = findBulkPropertyValue(allProperties, propName)
                if found then
                    return value
                end
            end
        end
    end

    local window, toolBar, propsFrame
    local scrollV, scrollH
    local categoryOrder
    local props, viewList, expanded, indexableProps, propEntries, autoUpdateObjs = {}, {}, {}, {}, {}, {}
    local inputBox, inputTextBox, inputProp
    local checkboxes, propCons = {}, {}
    local rowCons, rowChk, rowIco, winCons = {}, {}, {}, {}
    local hiddenPollRows = {}
    local hiddenExpanded = false
    local hiddenAvailable = false
    local hiddenSelection = nil
    local hiddenPollToken = 0
    local HIDDEN_POLL_INTERVAL = 0.5
    local HIDDEN_NIL = {}
    local HIDDEN_ABSENT = {}

    local function hiddenPropReadOnly(prop)
        local tags = prop and prop.Tags
        if not tags or not tags.ReadOnly then
            return false
        end
        return not (prop.IsHiddenProperty and type(setHiddenProperty) == "function")
    end

    local function disc(c)
        if c then
            pcall(
                function()
                    if c.Disconnect then
                        c:Disconnect()
                    end
                end
            )
        end
    end

    local function discArr(a)
        if not a then
            return
        end
        for i = 1, #a do
            disc(a[i])
            a[i] = nil
        end
    end

    local function closeObj(o)
        if o then
            pcall(
                function()
                    if o.Close then
                        o:Close()
                    end
                end
            )
        end
    end

    local function addWinCon(c)
        winCons[#winCons + 1] = c
        return c
    end

    local function addPropCon(c)
        propCons[#propCons + 1] = c
        return c
    end

    local table, string = table, string
    local getPropChangedSignal = game.GetPropertyChangedSignal
    local getAttributeChangedSignal = game.GetAttributeChangedSignal
    local isa = game.IsA
    local getAttribute = game.GetAttribute
    local setAttribute = game.SetAttribute
    local collectionService = service.CollectionService

    Properties.GuiElems = {}
    Properties.Index = 0
    Properties.ViewWidth = 0
    Properties.MinInputWidth = 100
    Properties.EntryIndent = 16
    Properties.EntryOffset = 4
    Properties.NameWidthCache = {}
    Properties.SubPropCache = {}
    Properties.ClassLists = {}
    Properties.SearchText = ""

    Properties.AddAttributeProp = {
        Category = "Attributes",
        Class = "",
        Name = "",
        SpecialRow = "AddAttribute",
        Tags = {}
    }
    Properties.AddTagProp = {
        Category = "Tags",
        Class = "",
        Name = "",
        SpecialRow = "AddTag",
        Tags = {}
    }
    Properties.SoundPreviewProp = {
        Category = "Data",
        ValueType = {Name = "SoundPlayer"},
        Class = "Sound",
        Name = "Preview",
        Tags = {}
    }

    Properties.IgnoreProps = {
        ["DataModel"] = {
            ["PrivateServerId"] = true,
            ["PrivateServerOwnerId"] = true,
            ["VIPServerId"] = true,
            ["VIPServerOwnerId"] = true
        }
    }

    Properties.ExpandableTypes = {
        ["Vector2"] = true,
        ["Vector3"] = true,
        ["UDim"] = true,
        ["UDim2"] = true,
        ["CFrame"] = true,
        ["Rect"] = true,
        ["PhysicalProperties"] = true,
        ["Ray"] = true,
        ["NumberRange"] = true,
        ["Faces"] = true,
        ["Axes"] = true
    }

    Properties.ExpandableProps = {
        ["Sound.SoundId"] = true
    }

    Properties.CollapsedCategories = {
        ["Surface Inputs"] = true,
        ["Surface"] = true,
        ["Hidden Properties"] = true
    }

    Properties.ConflictSubProps = {
        ["Vector2"] = {"X", "Y"},
        ["Vector3"] = {"X", "Y", "Z"},
        ["UDim"] = {"Scale", "Offset"},
        ["UDim2"] = {"X", "X.Scale", "X.Offset", "Y", "Y.Scale", "Y.Offset"},
        ["CFrame"] = {
            "Position",
            "Position.X",
            "Position.Y",
            "Position.Z",
            "RightVector",
            "RightVector.X",
            "RightVector.Y",
            "RightVector.Z",
            "UpVector",
            "UpVector.X",
            "UpVector.Y",
            "UpVector.Z",
            "LookVector",
            "LookVector.X",
            "LookVector.Y",
            "LookVector.Z"
        },
        ["Rect"] = {"Min.X", "Min.Y", "Max.X", "Max.Y"},
        ["PhysicalProperties"] = {"Density", "Elasticity", "ElasticityWeight", "Friction", "FrictionWeight"},
        ["Ray"] = {
            "Origin",
            "Origin.X",
            "Origin.Y",
            "Origin.Z",
            "Direction",
            "Direction.X",
            "Direction.Y",
            "Direction.Z"
        },
        ["NumberRange"] = {"Min", "Max"},
        ["Faces"] = {"Back", "Bottom", "Front", "Left", "Right", "Top"},
        ["Axes"] = {"X", "Y", "Z"}
    }

    Properties.ConflictIgnore = {
        ["BasePart"] = {
            ["ResizableFaces"] = true
        }
    }

    Properties.RoundableTypes = {
        ["float"] = true,
        ["double"] = true,
        ["Color3"] = true,
        ["UDim"] = true,
        ["UDim2"] = true,
        ["Vector2"] = true,
        ["Vector3"] = true,
        ["NumberRange"] = true,
        ["Rect"] = true,
        ["NumberSequence"] = true,
        ["ColorSequence"] = true,
        ["Ray"] = true,
        ["CFrame"] = true
    }

    Properties.TypeNameConvert = {
        ["number"] = "double",
        ["boolean"] = "bool"
    }

    Properties.ToNumberTypes = {
        ["int"] = true,
        ["int64"] = true,
        ["float"] = true,
        ["double"] = true
    }

    Properties.GetExecutorHiddenProps = function(obj)
        local result, seen = {}, {}

        local function valueTypeFor(value, descriptor)
            if type(descriptor) == "table" and type(descriptor.ValueType) == "table" then
                return descriptor.ValueType
            end

            local valueType = typeof(value)
            local category = "Other"
            local name = Properties.TypeNameConvert[valueType] or valueType

            if valueType == "Instance" then
                category = "Class"
                local okClass, className = pcall(function()
                    return value.ClassName
                end)
                name = okClass and className or "Instance"
            elseif valueType == "EnumItem" then
                category = "Enum"
                local okEnum, enumType = pcall(function()
                    return value.EnumType
                end)
                if okEnum and enumType then
                    name = tostring(enumType):gsub("^Enum%.", "")
                end
            elseif valueType == "nil" then
                name = "string"
            end

            return {Name = name, Category = category}
        end

        local function addHidden(name, value, descriptor)
            if type(name) ~= "string" or name == "" or seen[name] then
                return
            end

            if value == nil and hasDirectHiddenGetter then
                local okValue, fetchedValue = pcall(getHiddenProperty, obj, name)
                if okValue then
                    value = fetchedValue
                end
            end

            local okClass, className = pcall(function()
                return obj.ClassName
            end)

            seen[name] = true
            result[#result + 1] = {
                Name = name,
                DisplayName = name,
                Class = okClass and className or "Instance",
                Security = type(descriptor) == "table" and descriptor.Security or nil,
                Tags = {Hidden = true, NotScriptable = true},
                ValueType = valueTypeFor(value, descriptor),
                Serialization = type(descriptor) == "table" and descriptor.Serialization or nil,
                Category = "Hidden Properties",
                IsHiddenProperty = true,
                IsExecutorHiddenProperty = true
            }
        end

        local function consumeProperties(propertyTable, hiddenOnly)
            if type(propertyTable) ~= "table" then
                return
            end

            for key, value in propertyTable do
                local name, descriptor, propertyValue

                if type(key) == "string" then
                    name = key
                    propertyValue = value
                    if type(value) == "table" and type(value.Name) == "string" and
                        (value.ValueType or value.Tags or value.Security or value.Serialization or value.Category) then
                        descriptor = value
                        propertyValue = value.Value
                    end
                elseif type(value) == "string" then
                    name = value
                elseif type(value) == "table" and type(value.Name) == "string" then
                    name = value.Name
                    descriptor = value
                    propertyValue = value.Value
                end

                if name and not seen[name] then
                    if hiddenOnly then
                        addHidden(name, propertyValue, descriptor)
                    elseif type(isScriptable) == "function" then
                        local okScriptable, scriptable = pcall(isScriptable, obj, name)
                        if okScriptable and scriptable == false then
                            addHidden(name, propertyValue, descriptor)
                        end
                    end
                end
            end
        end

        local gotHidden = false
        if type(getHiddenProperties) == "function" then
            local hidden = getBulk(obj, getHiddenProperties)
            if type(hidden) == "table" then
                consumeProperties(hidden, true)
                gotHidden = true
            end
        end

        if not gotHidden and type(getProperties) == "function" and type(isScriptable) == "function" then
            local allProperties = getBulk(obj, getProperties)
            if allProperties then
                consumeProperties(allProperties, false)
            end
        end

        table.sort(result, function(a, b)
            return string.lower(a.Name) < string.lower(b.Name)
        end)

        return result
    end

    Properties.DefaultPropValue = {
        string = "",
        bool = false,
        double = 0,
        UDim = UDim.new(0, 0),
        UDim2 = UDim2.new(0, 0, 0, 0),
        BrickColor = BrickColor.new("Medium stone grey"),
        Color3 = Color3.new(1, 1, 1),
        Vector2 = Vector2.new(0, 0),
        Vector3 = Vector3.new(0, 0, 0),
        NumberSequence = NumberSequence.new(1),
        ColorSequence = ColorSequence.new(Color3.new(1, 1, 1)),
        NumberRange = NumberRange.new(0),
        Rect = Rect.new(0, 0, 0, 0)
    }

    Properties.AllowedAttributeTypes = {
        "string",
        "boolean",
        "number",
        "UDim",
        "UDim2",
        "BrickColor",
        "Color3",
        "Vector2",
        "Vector3",
        "NumberSequence",
        "ColorSequence",
        "NumberRange",
        "Rect"
    }

    local function getSelectedObjects()
        local result = {}
        local sList = Explorer and Explorer.Selection and Explorer.Selection.List
        if not sList then
            return result
        end
        for i = 1, #sList do
            local obj = sList[i].Obj
            if obj then
                result[#result + 1] = obj
            end
        end
        return result
    end

    local function copyText(text)
        if env and env.setclipboard then
            env.setclipboard(text)
        end
    end

    Properties.StringToValue = function(prop, str)
        local typeData = prop.ValueType
        local typeName = typeData.Name

        if typeName == "string" or typeName == "Content" then
            return str
        elseif Properties.ToNumberTypes[typeName] then
            return tonumber(str)
        elseif typeName == "Vector2" then
            local vals = str:gsub("[{}]", ""):split(",")
            local x, y = tonumber(vals[1]), tonumber(vals[2])
            if x and y and #vals >= 2 then
                return Vector2.new(x, y)
            end
        elseif typeName == "Vector3" then
            local vals = str:gsub("[{}]", ""):split(",")
            local x, y, z = tonumber(vals[1]), tonumber(vals[2]), tonumber(vals[3])
            if x and y and z and #vals >= 3 then
                return Vector3.new(x, y, z)
            end
        elseif typeName == "UDim" then
            local vals = str:gsub("[{}]", ""):split(",")
            local scale, offset = tonumber(vals[1]), tonumber(vals[2])
            if scale and offset and #vals >= 2 then
                return UDim.new(scale, offset)
            end
        elseif typeName == "UDim2" then
            local vals = str:gsub("[{}]", ""):split(",")
            local xScale, xOffset, yScale, yOffset =
                tonumber(vals[1]),
                tonumber(vals[2]),
                tonumber(vals[3]),
                tonumber(vals[4])
            if xScale and xOffset and yScale and yOffset and #vals >= 4 then
                return UDim2.new(xScale, xOffset, yScale, yOffset)
            end
        elseif typeName == "CFrame" then
            local v = str:gsub("[{}]", ""):split(",")
            if #v >= 12 then
                local n = {}
                for i = 1, 12 do
                    n[i] = tonumber(v[i])
                    if not n[i] then
                        return nil
                    end
                end
                local ok, res = pcall(CFrame.new, unpack(n))
                if ok then
                    return res
                end
            end
        elseif typeName == "Rect" then
            local v = str:gsub("[{}]", ""):split(",")
            if #v >= 4 then
                local n = {}
                for i = 1, 4 do
                    n[i] = tonumber(v[i])
                    if not n[i] then
                        return nil
                    end
                end
                local ok, res = pcall(Rect.new, unpack(n))
                if ok then
                    return res
                end
            end
        elseif typeName == "Ray" then
            local v = str:gsub("[{}]", ""):split(",")
            if #v >= 6 then
                local n = {}
                for i = 1, 6 do
                    n[i] = tonumber(v[i])
                    if not n[i] then
                        return nil
                    end
                end
                local ok1, org = pcall(Vector3.new, n[1], n[2], n[3])
                local ok2, dir = pcall(Vector3.new, n[4], n[5], n[6])
                if ok1 and ok2 then
                    return Ray.new(org, dir)
                end
            end
        elseif typeName == "NumberRange" then
            local v = str:gsub("[{}]", ""):split(",")
            if #v >= 1 then
                local a = tonumber(v[1])
                if not a then
                    return nil
                end
                if #v >= 2 then
                    local b = tonumber(v[2])
                    if not b then
                        return nil
                    end
                    return NumberRange.new(a, b)
                end
                return NumberRange.new(a)
            end
        elseif typeName == "Color3" then
            local v = str:gsub("[{}]", ""):split(",")
            if #v >= 3 then
                local r, g, b = tonumber(v[1]), tonumber(v[2]), tonumber(v[3])
                if r and g and b then
                    local ok, res = pcall(Color3.fromRGB, r, g, b)
                    if ok then
                        return res
                    end
                end
            end
        end

        if Settings.Properties.LoadstringInput then
            local loadFn = (env and env.loadstring) or loadstring
            if type(loadFn) == "function" then
                for _, source in {"return " .. str, str} do
                    local okLoad, chunk = pcall(loadFn, source)
                    if okLoad and type(chunk) == "function" then
                        local okExec, result = pcall(chunk)
                        if okExec and result ~= nil then
                            local resultType = typeof(result)
                            local convertedType = Properties.TypeNameConvert[resultType] or resultType
                            if typeData.Category == "Enum" and resultType == "EnumItem" then
                                return result
                            end
                            if convertedType == typeName then
                                return result
                            end
                            if (typeName == "string" or typeName == "Content") and type(result) == "string" then
                                return result
                            end
                        end
                    end
                end
            end
        end

        return nil
    end

    Properties.ValueToString = function(prop, val)
        local typeData = prop.ValueType
        local typeName = typeData.Name

        if typeName == "Color3" then
            return Lib.ColorToBytes(val)
        elseif typeName == "NumberRange" then
            return val.Min .. ", " .. val.Max
        end

        local ok, str = pcall(tostring, val)
        if ok then
            return str
        end

        local okType, valueType = pcall(typeof, val)
        valueType = okType and valueType or typeName
        return "<" .. tostring(valueType or type(val)) .. ">"
    end

    Properties.GetIndexableProps = function(obj, classData)
        if not Main.Elevated then
            if
                not pcall(
                    function()
                        return obj.ClassName
                    end
                )
             then
                return nil
            end
        end

        local ignoreProps = Properties.IgnoreProps[classData.Name] or {}

        local result = {}
        local count = 1
        local props = classData.Properties
        for i = 1, #props do
            local prop = props[i]
            if not ignoreProps[prop.Name] then
                local s =
                    pcall(
                    function()
                        return obj[prop.Name]
                    end
                )
                if s then
                    result[count] = prop
                    count = count + 1
                end
            end
        end

        return result
    end

    Properties.FindFirstObjWhichIsA = function(class)
        local classList = Properties.ClassLists[class] or {}
        if classList and #classList > 0 then
            return classList[1]
        end
        return nil
    end

    Properties.ComputeConflicts = function(p)
        local maxConflictCheck = Settings.Properties.MaxConflictCheck
        local sList = Explorer.Selection.List
        local classLists = Properties.ClassLists
        local stringSplit = string.split
        local t_clear = table.clear
        local conflictIgnore = Properties.ConflictIgnore
        local conflictMap = {}
        local propList = p and {p} or props

        if p then
            local gName = p.Class .. "." .. p.Name
            autoUpdateObjs[gName] = nil
            local subProps = Properties.ConflictSubProps[p.ValueType.Name] or {}
            for i = 1, #subProps do
                autoUpdateObjs[gName .. "." .. subProps[i]] = nil
            end
        else
            table.clear(autoUpdateObjs)
        end

        if #sList > 0 then
            for i = 1, #propList do
                local prop = propList[i]
                if prop.IsTag or prop.SpecialRow then
                    continue
                end
                local propName, propClass = prop.Name, prop.Class
                local typeData = prop.RootType or prop.ValueType
                if not typeData then
                    continue
                end
                local typeName = typeData.Name
                local attributeName = prop.AttributeName
                local gName = propClass .. "." .. propName

                local checked = 0
                local subProps = Properties.ConflictSubProps[typeName] or {}
                local subPropCount = #subProps
                local toCheck = subPropCount + 1
                local conflictsFound = 0
                local indexNames = {}
                local ignored = conflictIgnore[propClass] and conflictIgnore[propClass][propName]
                local truthyCheck = (typeName == "PhysicalProperties")
                local isAttribute = prop.IsAttribute
                local isMultiType = prop.MultiType

                t_clear(conflictMap)

                if not isMultiType then
                    local firstVal, firstObj, firstSet
                    local classList = classLists[prop.Class] or {}
                    if prop.IsHiddenProperty and not hiddenExpanded then
                        continue
                    end
                    if #classList == 1 and not isAttribute then
                        local obj = classList[1]
                        autoUpdateObjs[gName] = obj
                        for _, sub in subProps do
                            autoUpdateObjs[gName .. "." .. sub] = obj
                        end
                        continue
                    end
                    for c = 1, #classList do
                        local obj = classList[c]
                        if not firstSet then
                            if isAttribute then
                                firstVal = getAttribute(obj, attributeName)
                                if firstVal ~= nil then
                                    firstObj = obj
                                    firstSet = true
                                end
                            elseif prop.IsHiddenProperty then
                                if getHiddenProperty then
                                    local okHidden, hiddenValue = pcall(getHiddenProperty, obj, propName)
                                    if okHidden then
                                        firstVal = hiddenValue
                                        firstObj = obj
                                        firstSet = true
                                    end
                                end
                            else
                                firstVal = obj[propName]
                                firstObj = obj
                                firstSet = true
                            end
                            if ignored then
                                break
                            end
                        else
                            local propVal, skip
                            if isAttribute then
                                propVal = getAttribute(obj, attributeName)
                                if propVal == nil then
                                    skip = true
                                end
                            elseif prop.IsHiddenProperty then
                                if getHiddenProperty then
                                    local okHidden, hiddenValue = pcall(getHiddenProperty, obj, propName)
                                    if okHidden then
                                        propVal = hiddenValue
                                    else
                                        skip = true
                                    end
                                else
                                    skip = true
                                end
                            else
                                propVal = obj[propName]
                            end

                            if not skip then
                                if not conflictMap[1] then
                                    if truthyCheck then
                                        if (firstVal and true or false) ~= (propVal and true or false) then
                                            conflictMap[1] = true
                                            conflictsFound = conflictsFound + 1
                                        end
                                    elseif firstVal ~= propVal then
                                        conflictMap[1] = true
                                        conflictsFound = conflictsFound + 1
                                    end
                                end

                                if subPropCount > 0 then
                                    for sPropInd = 1, subPropCount do
                                        local indexes = indexNames[sPropInd]
                                        if not indexes then
                                            indexes = stringSplit(subProps[sPropInd], ".")
                                            indexNames[sPropInd] = indexes
                                        end

                                        local firstValSub = firstVal
                                        local propValSub = propVal

                                        for j = 1, #indexes do
                                            if not firstValSub or not propValSub then
                                                break
                                            end
                                            local indexName = indexes[j]
                                            firstValSub = firstValSub[indexName]
                                            propValSub = propValSub[indexName]
                                        end

                                        local mapInd = sPropInd + 1
                                        if not conflictMap[mapInd] and firstValSub ~= propValSub then
                                            conflictMap[mapInd] = true
                                            conflictsFound = conflictsFound + 1
                                        end
                                    end
                                end

                                if conflictsFound == toCheck then
                                    break
                                end
                            end
                        end

                        checked = checked + 1
                        if checked == maxConflictCheck then
                            break
                        end
                    end

                    if not conflictMap[1] then
                        autoUpdateObjs[gName] = firstObj
                    end
                    for sPropInd = 1, subPropCount do
                        if not conflictMap[sPropInd + 1] then
                            autoUpdateObjs[gName .. "." .. subProps[sPropInd]] = firstObj
                        end
                    end
                end
            end
        end

        if p then
            Properties.Refresh()
        end
    end

    Properties.ShowExplorerProps = function()
        local maxConflictCheck = Settings.Properties.MaxConflictCheck
        local sList = Explorer.Selection.List
        local selected = #sList == 1 and sList[1] or nil
        if selected ~= hiddenSelection then
            hiddenSelection = selected
            hiddenExpanded = false
            expanded["CAT_Hidden Properties"] = false
        end
        hiddenPollToken += 1
        hiddenPollRows = {}
        local hiddenClasses = {}
        hiddenAvailable = #sList > 0 and (type(getHiddenProperties) == "function" or
            (type(getProperties) == "function" and type(isScriptable) == "function"))
        local foundClasses = {}
        local propCount = 1
        local elevated = Main.Elevated
        local showDeprecated, showHidden = Settings.Properties.ShowDeprecated, Settings.Properties.ShowHidden
        local Classes = API.Classes
        local classLists = {}
        local lower = string.lower
        local RMDCustomOrders = RMD.PropertyOrders
        local getAttributes = game.GetAttributes
        local maxAttrs = Settings.Properties.MaxAttributes
        local showingAttrs = Settings.Properties.ShowAttributes
        local foundAttrs = {}
        local attrCount = 0
        local foundTags = {}
        local tagCount = 0
        local maxTags = 200
        local typeof = typeof
        local typeNameConvert = Properties.TypeNameConvert

        table.clear(props)

        for i = 1, #sList do
            local node = sList[i]
            local obj = node.Obj
            local class = node.Class
            if not class then
                class = obj.ClassName
                node.Class = class
            end

            local apiClass = Classes[class]
            while apiClass do
                local APIClassName = apiClass.Name
                if not foundClasses[APIClassName] then
                    local apiProps = indexableProps[APIClassName]
                    if not apiProps then
                        apiProps = Properties.GetIndexableProps(obj, apiClass)
                        if apiProps then indexableProps[APIClassName] = apiProps end
                    end
                    apiProps = apiProps or {}

                    local classVisibleNames = {}
                    for i = 1, #apiProps do
                        local prop = apiProps[i]
                        local tags = prop.Tags
                        if (not tags.Deprecated or showDeprecated) and (not tags.Hidden or showHidden) then
                            props[propCount] = prop
                            propCount = propCount + 1
                            classVisibleNames[prop.Name] = true
                        end
                    end

                    local hiddenList = API.HiddenProperties and API.HiddenProperties[APIClassName]
                    if hiddenList then
                        for i = 1, #hiddenList do
                            local hiddenProp = hiddenList[i]
                            if not classVisibleNames[hiddenProp.Name] then
                                props[propCount] = hiddenProp
                                propCount = propCount + 1
                                classVisibleNames[hiddenProp.Name] = true
                            end
                        end
                    end
                    foundClasses[APIClassName] = true
                end

                local classList = classLists[APIClassName]
                if not classList then
                    classList = {}
                    classLists[APIClassName] = classList
                end
                classList[#classList + 1] = obj

                apiClass = apiClass.Superclass
            end

            if hiddenExpanded and hiddenAvailable and not hiddenClasses[class] then
                hiddenClasses[class] = true
                local executorHidden = Properties.GetExecutorHiddenProps(obj)
                if #executorHidden > 0 then
                    local existingNames = {}
                    for propIndex = 1, propCount - 1 do
                        local existingProp = props[propIndex]
                        if existingProp and existingProp.Name then
                            existingNames[existingProp.Name] = true
                        end
                    end

                    local dynamicClassList = classLists[class]
                    if not dynamicClassList then
                        dynamicClassList = {}
                        classLists[class] = dynamicClassList
                    end
                    if not table.find(dynamicClassList, obj) then
                        dynamicClassList[#dynamicClassList + 1] = obj
                    end

                    for hiddenIndex = 1, #executorHidden do
                        local hiddenProp = executorHidden[hiddenIndex]
                        if not existingNames[hiddenProp.Name] then
                            props[propCount] = hiddenProp
                            propCount = propCount + 1
                            existingNames[hiddenProp.Name] = true
                        end
                    end
                end
            end

            if showingAttrs and attrCount < maxAttrs then
                local attrs = getAttributes(obj)
                for name, val in attrs do
                    local typ = typeof(val)
                    if not foundAttrs[name] then
                        local category = (typ == "Instance" and "Class") or (typ == "EnumItem" and "Enum") or "Other"
                        local valType = {Name = typeNameConvert[typ] or typ, Category = category}
                        local attrProp = {
                            IsAttribute = true,
                            Name = "ATTR_" .. name,
                            AttributeName = name,
                            DisplayName = name,
                            Class = "Instance",
                            ValueType = valType,
                            Category = "Attributes",
                            Tags = {}
                        }
                        props[propCount] = attrProp
                        propCount = propCount + 1
                        attrCount = attrCount + 1
                        foundAttrs[name] = {typ, attrProp}
                        if attrCount == maxAttrs then
                            break
                        end
                    elseif foundAttrs[name][1] ~= typ then
                        foundAttrs[name][2].MultiType = true
                        foundAttrs[name][2].Tags.ReadOnly = true
                        foundAttrs[name][2].ValueType = {Name = "string"}
                    end
                end
            end

            if collectionService and tagCount < maxTags then
                local okTags, tags = pcall(collectionService.GetTags, collectionService, obj)
                if okTags and type(tags) == "table" then
                    for _, tagName in tags do
                        if not foundTags[tagName] then
                            local tagProp = {
                                IsTag = true,
                                Name = "TAG_" .. tagName,
                                TagName = tagName,
                                DisplayName = tagName,
                                Class = "Instance",
                                ValueType = {Name = "bool"},
                                Category = "Tags",
                                Tags = {ReadOnly = true}
                            }
                            props[propCount] = tagProp
                            propCount = propCount + 1
                            tagCount = tagCount + 1
                            foundTags[tagName] = tagProp
                            if tagCount == maxTags then
                                break
                            end
                        end
                    end
                end
            end
        end

        Properties.ClassLists = classLists
        Properties.ComputeConflicts()

        if #props > 0 then
            props[#props + 1] = Properties.AddAttributeProp
            props[#props + 1] = Properties.AddTagProp
        end

        table.sort(
            props,
            function(a, b)
                if a.Category ~= b.Category then
                    return (categoryOrder[a.Category] or 9999) < (categoryOrder[b.Category] or 9999)
                else
                    local aOrder = (RMDCustomOrders[a.Class] and RMDCustomOrders[a.Class][a.Name]) or 9999999
                    local bOrder = (RMDCustomOrders[b.Class] and RMDCustomOrders[b.Class][b.Name]) or 9999999
                    if aOrder ~= bOrder then
                        return aOrder < bOrder
                    else
                        return lower(a.Name) < lower(b.Name)
                    end
                end
            end
        )

        Properties.Update()
        Properties.Refresh()
    end

    Properties.OnSelectionChanged = function()
        hiddenSelection = nil
        hiddenExpanded = false
        expanded["CAT_Hidden Properties"] = false
        hiddenPollToken += 1
        hiddenPollRows = {}
        discArr(propCons)
        if window and window:IsContentVisible() then
            Properties.ShowExplorerProps()
        else
            table.clear(props)
            table.clear(viewList)
            table.clear(autoUpdateObjs)
            Properties.ClassLists = {}
            inputProp = nil
        end
    end

    Properties.UpdateView = function()
        local pf = propsFrame
        if not pf or not pf.Parent then
            return
        end

        local maxY = pf.Parent.AbsoluteSize.Y
        local maxX = pf.Parent.AbsoluteSize.X

        if maxX < 1 then
            maxX = 1
        end
        if maxY < 1 then
            maxY = 1
        end

        local maxEnt = math.max(1, math.ceil(maxY / 23))

        local totW = (Properties.ViewWidth + Properties.MinInputWidth)
        scrollV.VisibleSpace = maxEnt
        scrollV.TotalSpace = #viewList + 1

        scrollH.VisibleSpace = maxX
        scrollH.TotalSpace = totW

        scrollV.Gui.Visible = (#viewList + 1) > maxEnt
        scrollH.Gui.Visible = (Settings.Properties.ScaleType == 0) and (totW > maxX)

        local wOff = scrollV.Gui.Visible and -16 or 0
        local hOff = scrollH.Gui.Visible and -39 or -23

        local newSz = UDim2.new(1, wOff, 1, hOff)

        if pf.Size ~= newSz then
            pf.Size = newSz
            task.defer(Properties.UpdateView)
            return
        end

        if scrollV.Gui.Visible and scrollH.Gui.Visible then
            scrollV.Gui.Size = UDim2.new(0, 16, 1, -39)
            scrollH.Gui.Size = UDim2.new(1, -16, 0, 16)
            Properties.Window.GuiElems.Content.ScrollCorner.Visible = true
        else
            scrollV.Gui.Size = UDim2.new(0, 16, 1, -23)
            scrollH.Gui.Size = UDim2.new(1, 0, 0, 16)
            Properties.Window.GuiElems.Content.ScrollCorner.Visible = false
        end

        scrollV:Update()
        scrollH:Update()
        Properties.Index = scrollV.Index
    end

    Properties.MakeSubProp = function(prop, subName, valueType, displayName)
        local subProp = {}
        for i, v in prop do
            subProp[i] = v
        end
        subProp.RootType = subProp.RootType or subProp.ValueType
        subProp.ValueType = valueType
        subProp.SubName = subProp.SubName and (subProp.SubName .. subName) or subName
        subProp.DisplayName = displayName
        return subProp
    end

    Properties.GetExpandedProps = function(prop)
        local result = {}
        local typeName = prop.ValueType.Name
        local makeSubProp = Properties.MakeSubProp

        local handlers = {
            Vector2 = function()
                result[1] = makeSubProp(prop, ".X", {Name = "float"})
                result[2] = makeSubProp(prop, ".Y", {Name = "float"})
            end,
            Vector3 = function()
                result[1] = makeSubProp(prop, ".X", {Name = "float"})
                result[2] = makeSubProp(prop, ".Y", {Name = "float"})
                result[3] = makeSubProp(prop, ".Z", {Name = "float"})
            end,
            CFrame = function()
                result[1] = makeSubProp(prop, ".Position", {Name = "Vector3"})
                result[2] = makeSubProp(prop, ".RightVector", {Name = "Vector3"})
                result[3] = makeSubProp(prop, ".UpVector", {Name = "Vector3"})
                result[4] = makeSubProp(prop, ".LookVector", {Name = "Vector3"})
            end,
            UDim = function()
                result[1] = makeSubProp(prop, ".Scale", {Name = "float"})
                result[2] = makeSubProp(prop, ".Offset", {Name = "int"})
            end,
            UDim2 = function()
                result[1] = makeSubProp(prop, ".X", {Name = "UDim"})
                result[2] = makeSubProp(prop, ".Y", {Name = "UDim"})
            end,
            Rect = function()
                result[1] = makeSubProp(prop, ".Min.X", {Name = "float"}, "X0")
                result[2] = makeSubProp(prop, ".Min.Y", {Name = "float"}, "Y0")
                result[3] = makeSubProp(prop, ".Max.X", {Name = "float"}, "X1")
                result[4] = makeSubProp(prop, ".Max.Y", {Name = "float"}, "Y1")
            end,
            PhysicalProperties = function()
                result[1] = makeSubProp(prop, ".Density", {Name = "float"})
                result[2] = makeSubProp(prop, ".Elasticity", {Name = "float"})
                result[3] = makeSubProp(prop, ".ElasticityWeight", {Name = "float"})
                result[4] = makeSubProp(prop, ".Friction", {Name = "float"})
                result[5] = makeSubProp(prop, ".FrictionWeight", {Name = "float"})
            end,
            Ray = function()
                result[1] = makeSubProp(prop, ".Origin", {Name = "Vector3"})
                result[2] = makeSubProp(prop, ".Direction", {Name = "Vector3"})
            end,
            NumberRange = function()
                result[1] = makeSubProp(prop, ".Min", {Name = "float"})
                result[2] = makeSubProp(prop, ".Max", {Name = "float"})
            end,
            Faces = function()
                result[1] = makeSubProp(prop, ".Back", {Name = "bool"})
                result[2] = makeSubProp(prop, ".Bottom", {Name = "bool"})
                result[3] = makeSubProp(prop, ".Front", {Name = "bool"})
                result[4] = makeSubProp(prop, ".Left", {Name = "bool"})
                result[5] = makeSubProp(prop, ".Right", {Name = "bool"})
                result[6] = makeSubProp(prop, ".Top", {Name = "bool"})
            end,
            Axes = function()
                result[1] = makeSubProp(prop, ".X", {Name = "bool"})
                result[2] = makeSubProp(prop, ".Y", {Name = "bool"})
                result[3] = makeSubProp(prop, ".Z", {Name = "bool"})
            end
        }

        local handler = handlers[typeName]
        if handler then
            handler()
        end

        if prop.Name == "SoundId" and prop.Class == "Sound" then
            result[1] = Properties.SoundPreviewProp
        end

        return result
    end

    Properties.Update = function()
        table.clear(viewList)

        local nameWidthCache = Properties.NameWidthCache
        local lastCategory
        local count = 1
        local maxWidth, maxDepth = 0, 1

        local textServ = service.TextService
        local getTextSize = textServ.GetTextSize
        local font = Enum.Font.SourceSans
        local size = Vector2.new(math.huge, 20)
        local stringSplit = string.split
        local entryIndent = Properties.EntryIndent
        local isFirstScaleType = Settings.Properties.ScaleType == 0
        local find, lower = string.find, string.lower
        local searchText = (#Properties.SearchText > 0 and lower(Properties.SearchText))

        local function recur(list, depth)
            for i = 1, #list do
                local prop = list[i]
                local propName = prop.Name
                local subName = prop.SubName
                local category = prop.Category

                local visible
                if searchText and depth == 1 then
                    if find(lower(propName), searchText, 1, true) then
                        visible = true
                    end
                else
                    visible = true
                end

                if visible and lastCategory ~= category then
                    viewList[count] = {CategoryName = category}
                    count = count + 1
                    lastCategory = category
                end

                if (expanded["CAT_" .. category] and visible) or prop.SpecialRow then
                    if depth > 1 then
                        prop.Depth = depth
                        if depth > maxDepth then
                            maxDepth = depth
                        end
                    end

                    if isFirstScaleType then
                        local nameArr = subName and stringSplit(subName, ".")
                        local displayName = prop.DisplayName or (nameArr and nameArr[#nameArr]) or propName

                        local nameWidth = nameWidthCache[displayName]
                        if not nameWidth then
                            nameWidth = getTextSize(textServ, displayName, 14, font, size).X
                            nameWidthCache[displayName] = nameWidth
                        end

                        local totalWidth = nameWidth + entryIndent * depth
                        if totalWidth > maxWidth then
                            maxWidth = totalWidth
                        end
                    end

                    viewList[count] = prop
                    count = count + 1

                    local fullName = prop.Class .. "." .. prop.Name .. (prop.SubName or "")
                    if expanded[fullName] then
                        local nextDepth = depth + 1
                        local expandedProps = Properties.GetExpandedProps(prop)
                        if #expandedProps > 0 then
                            recur(expandedProps, nextDepth)
                        end
                    end
                end
            end
        end

        recur(props, 1)
        if hiddenAvailable then
            local found = false
            for _, item in viewList do
                if item.CategoryName == "Hidden Properties" then found = true; break end
            end
            if not found then viewList[#viewList + 1] = {CategoryName = "Hidden Properties"} end
        end

        inputProp = nil
        Properties.ViewWidth = maxWidth + 9 + Properties.EntryOffset
        Properties.UpdateView()
    end

    Properties.NewPropEntry = function(index)
        local newEntry = Properties.EntryTemplate:Clone()
        local nameFrame = newEntry.NameFrame
        local valueFrame = newEntry.ValueFrame
        local newCheckbox = Lib.Checkbox.new(1)
        newCheckbox.Gui.Position = UDim2.new(0, 3, 0, 3)
        newCheckbox.Gui.Parent = valueFrame
        checkboxes[index] = newCheckbox
        rowChk[index] = newCheckbox

        local c =
            Main.Connect(newCheckbox.OnInput,
            function()
                local prop = viewList[index + Properties.Index]
                if not prop then
                    return
                end

                if prop.ValueType.Name == "PhysicalProperties" then
                    Properties.SetProp(prop, newCheckbox.Toggled and true or nil)
                else
                    Properties.SetProp(prop, newCheckbox.Toggled)
                end
            end
        )

        rowCons[index] = rowCons[index] or {}
        local function addCon(x)
            rowCons[index][#rowCons[index] + 1] = x
            return x
        end

        addCon(c)

        local iconFrame = Main.MiscIcons:GetLabel()
        iconFrame.Position = UDim2.new(0, 2, 0, 3)
        iconFrame.Parent = newEntry.ValueFrame.RightButton
        rowIco[index] = iconFrame

        newEntry.Position = UDim2.new(0, 0, 0, 23 * (index - 1))

        addCon(
            Main.Connect(nameFrame.Expand.InputBegan,
                function(input)
                    local prop = viewList[index + Properties.Index]
                    if not prop or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                        return
                    end

                    local fullName =
                        (prop.CategoryName and "CAT_" .. prop.CategoryName) or
                        prop.Class .. "." .. prop.Name .. (prop.SubName or "")

                    Main.MiscIcons:DisplayByKey(
                        newEntry.NameFrame.Expand.Icon,
                        expanded[fullName] and "Collapse_Over" or "Expand_Over"
                    )
                end
            )
        )

        addCon(
            Main.Connect(nameFrame.Expand.InputEnded,
                function(input)
                    local prop = viewList[index + Properties.Index]
                    if not prop or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                        return
                    end

                    local fullName =
                        (prop.CategoryName and "CAT_" .. prop.CategoryName) or
                        prop.Class .. "." .. prop.Name .. (prop.SubName or "")

                    Main.MiscIcons:DisplayByKey(
                        newEntry.NameFrame.Expand.Icon,
                        expanded[fullName] and "Collapse" or "Expand"
                    )
                end
            )
        )

        addCon(
            Main.Connect(nameFrame.Expand.MouseButton1Down,
                function()
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end

                    local fullName =
                        (prop.CategoryName and "CAT_" .. prop.CategoryName) or
                        prop.Class .. "." .. prop.Name .. (prop.SubName or "")
                    if
                        not prop.CategoryName and not Properties.ExpandableTypes[prop.ValueType and prop.ValueType.Name] and
                            not Properties.ExpandableProps[fullName]
                     then
                        return
                    end

                    expanded[fullName] = not expanded[fullName]
                    if fullName == "CAT_Hidden Properties" then
                        hiddenExpanded = expanded[fullName] == true
                        Properties.ShowExplorerProps()
                    else
                        Properties.Update()
                        Properties.Refresh()
                    end
                end
            )
        )

        addCon(
            Main.Connect(nameFrame.PropName.InputBegan,
                function(input)
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end
                    if input.UserInputType == Enum.UserInputType.MouseMovement and not nameFrame.PropName.TextFits then
                        local fullNameFrame = Properties.FullNameFrame
                        local nameArr = string.split(prop.Class .. "." .. prop.Name .. (prop.SubName or ""), ".")
                        local dispName = prop.DisplayName or nameArr[#nameArr]
                        local sizeX =
                            service.TextService:GetTextSize(
                            dispName,
                            14,
                            Enum.Font.SourceSans,
                            Vector2.new(math.huge, 20)
                        ).X

                        fullNameFrame.TextLabel.Text = dispName
                        fullNameFrame.Size = UDim2.new(0, sizeX + 4, 0, 22)
                        fullNameFrame.Visible = true
                        Properties.FullNameFrameIndex = index
                        Properties.FullNameFrameAttach.SetData(fullNameFrame, {Target = nameFrame})
                        Properties.FullNameFrameAttach.Enable()
                    end
                end
            )
        )

        addCon(
            Main.Connect(nameFrame.PropName.InputEnded,
                function(input)
                    if
                        input.UserInputType == Enum.UserInputType.MouseMovement and
                            Properties.FullNameFrameIndex == index
                     then
                        Properties.FullNameFrame.Visible = false
                        Properties.FullNameFrameAttach.Disable()
                    end
                end
            )
        )

        addCon(
            Main.Connect(valueFrame.ValueBox.MouseButton1Down,
                function()
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end
                    Properties.SetInputProp(prop, index)
                end
            )
        )

        addCon(
            Main.Connect(valueFrame.ColorButton.MouseButton1Down,
                function()
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end
                    Properties.SetInputProp(prop, index, "color")
                end
            )
        )

        addCon(
            Main.Connect(valueFrame.RightButton.MouseButton1Click,
                function()
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end

                    local fullName = prop.Class .. "." .. prop.Name .. (prop.SubName or "")
                    local inputFullName =
                        inputProp and (inputProp.Class .. "." .. inputProp.Name .. (inputProp.SubName or ""))

                    if fullName == inputFullName and inputProp.ValueType.Category == "Class" then
                        inputProp = nil
                        Properties.SetProp(prop, nil)
                    else
                        Properties.SetInputProp(prop, index, "right")
                    end
                end
            )
        )

        addCon(
            Main.Connect(nameFrame.ToggleAttributes.MouseButton1Click,
                function()
                    Settings.Properties.ShowAttributes = not Settings.Properties.ShowAttributes
                    Properties.ShowExplorerProps()
                end
            )
        )

        addCon(
            Main.Connect(newEntry.RowButton.MouseButton1Click,
                function()
                    local prop = viewList[index + Properties.Index]
                    if prop and prop.SpecialRow == "AddTag" then
                        Properties.DisplayAddTagWindow()
                    else
                        Properties.DisplayAddAttributeWindow()
                    end
                end
            )
        )

        addCon(
            Main.Connect(newEntry.EditAttributeButton.MouseButton1Down,
                function()
                    local prop = viewList[index + Properties.Index]
                    if not prop then
                        return
                    end
                    Properties.DisplayAttributeContext(prop)
                end
            )
        )

        addCon(
            Main.Connect(valueFrame.SoundPreview.ControlButton.MouseButton1Click,
                function()
                    if Properties.PreviewSound and Properties.PreviewSound.Playing then
                        Properties.SetSoundPreview(false)
                    else
                        local soundObj = Properties.FindFirstObjWhichIsA("Sound")
                        if soundObj then
                            Properties.SetSoundPreview(soundObj)
                        end
                    end
                end
            )
        )

        addCon(
            Main.Connect(valueFrame.SoundPreview.InputBegan,
                function(input)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                        return
                    end

                    local releaseEvent, mouseEvent
                    releaseEvent =
                        addCon(
                        Main.Connect(service.UserInputService.InputEnded,
                            function(input)
                                if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                                    return
                                end
                                disc(releaseEvent)
                                disc(mouseEvent)
                            end
                        )
                    )

                    local timeLine = newEntry.ValueFrame.SoundPreview.TimeLine
                    local soundObj = Properties.FindFirstObjWhichIsA("Sound")
                    if soundObj then
                        Properties.SetSoundPreview(soundObj, true)
                    end

                    local function update(input)
                        local sound = Properties.PreviewSound
                        if not sound or sound.TimeLength == 0 then
                            return
                        end

                        local mouseX = input.Position.X
                        local timeLineSize = timeLine.AbsoluteSize
                        local relaX = mouseX - timeLine.AbsolutePosition.X

                        if timeLineSize.X <= 1 then
                            return
                        end
                        if relaX < 0 then
                            relaX = 0
                        elseif relaX >= timeLineSize.X then
                            relaX = timeLineSize.X - 1
                        end

                        local perc = (relaX / (timeLineSize.X - 1))
                        sound.TimePosition = perc * sound.TimeLength
                        timeLine.Slider.Position = UDim2.new(perc, -4, 0, -8)
                    end

                    update(input)

                    mouseEvent =
                        addCon(
                        Main.Connect(service.UserInputService.InputChanged,
                            function(input)
                                if input.UserInputType == Enum.UserInputType.MouseMovement then
                                    update(input)
                                end
                            end
                        )
                    )
                end
            )
        )

        newEntry.Parent = propsFrame

        return {
            Gui = newEntry,
            GuiElems = {
                NameFrame = nameFrame,
                ValueFrame = valueFrame,
                PropName = nameFrame.PropName,
                ValueBox = valueFrame.ValueBox,
                Expand = nameFrame.Expand,
                ColorButton = valueFrame.ColorButton,
                ColorPreview = valueFrame.ColorButton.ColorPreview,
                Gradient = valueFrame.ColorButton.ColorPreview.UIGradient,
                EnumArrow = valueFrame.EnumArrow,
                Checkbox = valueFrame.Checkbox,
                RightButton = valueFrame.RightButton,
                RightButtonIcon = iconFrame,
                RowButton = newEntry.RowButton,
                EditAttributeButton = newEntry.EditAttributeButton,
                ToggleAttributes = nameFrame.ToggleAttributes,
                SoundPreview = valueFrame.SoundPreview,
                SoundPreviewSlider = valueFrame.SoundPreview.TimeLine.Slider
            }
        }
    end

    Properties.GetSoundPreviewEntry = function()
        for i = 1, #viewList do
            if viewList[i] == Properties.SoundPreviewProp then
                return propEntries[i - Properties.Index]
            end
        end
    end

    Properties.SetSoundPreview = function(soundObj, noplay)
        local sound = Properties.PreviewSound
        if not sound then
            sound = Instance.new("Sound")
            sound.Name = "Preview"
            addWinCon(
                Main.Connect(sound.Paused,
                    function()
                        local entry = Properties.GetSoundPreviewEntry()
                        if entry then
                            Main.MiscIcons:DisplayByKey(entry.GuiElems.SoundPreview.ControlButton.Icon, "Play")
                        end
                    end
                )
            )
            addWinCon(
                Main.Connect(sound.Resumed,
                    function()
                        Properties.Refresh()
                    end
                )
            )
            addWinCon(
                Main.Connect(sound.Ended,
                    function()
                        local entry = Properties.GetSoundPreviewEntry()
                        if entry then
                            entry.GuiElems.SoundPreviewSlider.Position = UDim2.new(0, -4, 0, -8)
                        end
                        Properties.Refresh()
                    end
                )
            )
            sound.Parent = window.Gui
            Properties.PreviewSound = sound
        end

        if not soundObj then
            pcall(
                function()
                    sound:Pause()
                end
            )
        else
            local newId = sound.SoundId ~= soundObj.SoundId
            pcall(
                function()
                    sound.SoundId = soundObj.SoundId
                    sound.PlaybackSpeed = soundObj.PlaybackSpeed
                    sound.Volume = soundObj.Volume
                    if newId then
                        sound.TimePosition = 0
                    end
                    if not noplay then
                        sound:Resume()
                    end
                end
            )

            coroutine.wrap(
                function()
                    local pt = tick()
                    Properties.SoundPreviewTime = pt
                    while Properties.SoundPreviewTime == pt do
                        local snd = Properties.PreviewSound
                        if not snd or not snd.Parent then
                            break
                        end
                        local okPlay, playing =
                            pcall(
                            function()
                                return snd.Playing
                            end
                        )
                        if not okPlay or not playing then
                            break
                        end
                        local entry = Properties.GetSoundPreviewEntry()
                        if entry then
                            local okTL, tl =
                                pcall(
                                function()
                                    return snd.TimeLength
                                end
                            )
                            local okTP, tp =
                                pcall(
                                function()
                                    return snd.TimePosition
                                end
                            )
                            if okTL and okTP then
                                local perc = tp / ((tl == 0 and 1) or tl)
                                entry.GuiElems.SoundPreviewSlider.Position = UDim2.new(perc, -4, 0, -8)
                            end
                        end
                        Lib.FastWait()
                    end
                end
            )()
            Properties.Refresh()
        end
    end

    Properties.DisplayAttributeContext = function(prop)
        local context = Properties.AttributeContext
        if not context then
            context = Lib.ContextMenu.new()
            context.Iconless = true
            context.Width = 110
            Properties.AttributeContext = context
        end
        context:Clear()

        if prop and prop.IsTag then
            context:Add(
                {
                    Name = "Copy Tag",
                    OnClick = function()
                        copyText(prop.TagName or "")
                    end
                }
            )
            context:Add(
                {
                    Name = "Copy Tags",
                    OnClick = function()
                        local tagMap = {}
                        local tagList = {}
                        if collectionService then
                            local selected = getSelectedObjects()
                            for i = 1, #selected do
                                local okTags, tags = pcall(collectionService.GetTags, collectionService, selected[i])
                                if okTags and type(tags) == "table" then
                                    for _, tagName in tags do
                                        if not tagMap[tagName] then
                                            tagMap[tagName] = true
                                            tagList[#tagList + 1] = tagName
                                        end
                                    end
                                end
                            end
                        end
                        table.sort(tagList)
                        copyText(table.concat(tagList, "\n"))
                    end
                }
            )
            context:Add(
                {
                    Name = "Remove",
                    OnClick = function()
                        if collectionService and prop.TagName then
                            local selected = getSelectedObjects()
                            for i = 1, #selected do
                                pcall(collectionService.RemoveTag, collectionService, selected[i], prop.TagName)
                            end
                        end
                        Properties.ShowExplorerProps()
                    end
                }
            )

            context:Show()
            return
        end

        context:Add(
            {
                Name = "Edit",
                OnClick = function()
                    Properties.DisplayAddAttributeWindow(prop)
                end
            }
        )
        context:Add(
            {
                Name = "Delete",
                OnClick = function()
                    Properties.SetProp(prop, nil, true)
                    Properties.ShowExplorerProps()
                end
            }
        )

        context:Show()
    end

    Properties.DisplayAddTagWindow = function()
        local win = Properties.AddTagWindow
        if not win then
            win = Lib.Window.new()
            win.Alignable = false
            win.Resizable = false
            win:SetTitle("Add Tag")
            win:SetSize(240, 95)

            local saveButton = Lib.Button.new()
            local nameLabel = Lib.Label.new()
            nameLabel.Text = "Tag"
            nameLabel.Position = UDim2.new(0, 20, 0, 10)
            nameLabel.Size = UDim2.new(0, 45, 0, 20)
            win:Add(nameLabel)

            local nameBox = Lib.ViewportTextBox.new()
            nameBox.Position = UDim2.new(0, 65, 0, 10)
            nameBox.Size = UDim2.new(1, -70, 0, 20)
            win:Add(nameBox, "NameBox")
            Main.Connect(nameBox.TextBox:GetPropertyChangedSignal("Text"),
                function()
                    saveButton:SetDisabled(#nameBox:GetText() == 0)
                end
            )

            local errorLabel = Lib.Label.new()
            errorLabel.Text = ""
            errorLabel.Position = UDim2.new(0, 5, 1, -45)
            errorLabel.Size = UDim2.new(1, -10, 0, 20)
            errorLabel.TextColor3 = Settings.Theme.Important
            win:Add(errorLabel, "Error")

            local cancelButton = Lib.Button.new()
            cancelButton.Text = "Cancel"
            cancelButton.Position = UDim2.new(1, -97, 1, -25)
            cancelButton.Size = UDim2.new(0, 92, 0, 20)
            Main.Connect(cancelButton.OnClick,
                function()
                    win:Close()
                end
            )
            win:Add(cancelButton)

            saveButton.Text = "Save"
            saveButton.Position = UDim2.new(0, 5, 1, -25)
            saveButton.Size = UDim2.new(0, 92, 0, 20)
            Main.Connect(saveButton.OnClick,
                function()
                    if not collectionService then
                        errorLabel.Text = "Error: CollectionService unavailable"
                        return
                    end
                    local tagName = nameBox:GetText()
                    if tagName == "" then
                        errorLabel.Text = "Error: tag name is empty"
                        return
                    end
                    local selected = getSelectedObjects()
                    for i = 1, #selected do
                        pcall(collectionService.AddTag, collectionService, selected[i], tagName)
                    end
                    Properties.ShowExplorerProps()
                    win:Close()
                end
            )
            win:Add(saveButton, "SaveButton")

            Properties.AddTagWindow = win
        end

        win:SetTitle("Add Tag")
        win.Elements.Error.Text = ""
        win.Elements.NameBox:SetText("")
        win.Elements.SaveButton:SetDisabled(true)
        win:Show()
    end

    Properties.DisplayAddAttributeWindow = function(editAttr)
        local win = Properties.AddAttributeWindow
        if not win then
            win = Lib.Window.new()
            win.Alignable = false
            win.Resizable = false
            win:SetTitle("Add Attribute")
            win:SetSize(200, 130)

            local saveButton = Lib.Button.new()
            local nameLabel = Lib.Label.new()
            nameLabel.Text = "Name"
            nameLabel.Position = UDim2.new(0, 30, 0, 10)
            nameLabel.Size = UDim2.new(0, 40, 0, 20)
            win:Add(nameLabel)

            local nameBox = Lib.ViewportTextBox.new()
            nameBox.Position = UDim2.new(0, 75, 0, 10)
            nameBox.Size = UDim2.new(0, 120, 0, 20)
            win:Add(nameBox, "NameBox")
            Main.Connect(nameBox.TextBox:GetPropertyChangedSignal("Text"),
                function()
                    saveButton:SetDisabled(#nameBox:GetText() == 0)
                end
            )

            local typeLabel = Lib.Label.new()
            typeLabel.Text = "Type"
            typeLabel.Position = UDim2.new(0, 30, 0, 40)
            typeLabel.Size = UDim2.new(0, 40, 0, 20)
            win:Add(typeLabel)

            local typeChooser = Lib.DropDown.new()
            typeChooser.CanBeEmpty = false
            typeChooser.Position = UDim2.new(0, 75, 0, 40)
            typeChooser.Size = UDim2.new(0, 120, 0, 20)
            typeChooser:SetOptions(Properties.AllowedAttributeTypes)
            win:Add(typeChooser, "TypeChooser")

            local errorLabel = Lib.Label.new()
            errorLabel.Text = ""
            errorLabel.Position = UDim2.new(0, 5, 1, -45)
            errorLabel.Size = UDim2.new(1, -10, 0, 20)
            errorLabel.TextColor3 = Settings.Theme.Important
            win.ErrorLabel = errorLabel
            win:Add(errorLabel, "Error")

            local cancelButton = Lib.Button.new()
            cancelButton.Text = "Cancel"
            cancelButton.Position = UDim2.new(1, -97, 1, -25)
            cancelButton.Size = UDim2.new(0, 92, 0, 20)
            Main.Connect(cancelButton.OnClick,
                function()
                    win:Close()
                end
            )
            win:Add(cancelButton)

            saveButton.Text = "Save"
            saveButton.Position = UDim2.new(0, 5, 1, -25)
            saveButton.Size = UDim2.new(0, 92, 0, 20)
            Main.Connect(saveButton.OnClick,
                function()
                    local name = nameBox:GetText()
                    if #name > 100 then
                        errorLabel.Text = "Error: Name over 100 chars"
                        return
                    elseif name:sub(1, 3) == "RBX" then
                        errorLabel.Text = "Error: Name begins with 'RBX'"
                        return
                    end

                    local typ = typeChooser.Selected
                    local valType = {Name = Properties.TypeNameConvert[typ] or typ, Category = "DataType"}
                    local attrProp = {
                        IsAttribute = true,
                        Name = "ATTR_" .. name,
                        AttributeName = name,
                        DisplayName = name,
                        Class = "Instance",
                        ValueType = valType,
                        Category = "Attributes",
                        Tags = {}
                    }

                    Settings.Properties.ShowAttributes = true
                    Properties.SetProp(
                        attrProp,
                        Properties.DefaultPropValue[valType.Name],
                        true,
                        Properties.EditingAttribute
                    )
                    Properties.ShowExplorerProps()
                    win:Close()
                end
            )
            win:Add(saveButton, "SaveButton")

            Properties.AddAttributeWindow = win
        end

        Properties.EditingAttribute = editAttr
        win:SetTitle(editAttr and "Edit Attribute " .. editAttr.AttributeName or "Add Attribute")
        win.Elements.Error.Text = ""
        win.Elements.NameBox:SetText("")
        win.Elements.SaveButton:SetDisabled(true)
        win.Elements.TypeChooser:SetSelected(1)
        win:Show()
    end

    Properties.IsTextEditable = function(prop)
        local typeData = prop.ValueType
        local typeName = typeData.Name
        return typeName ~= "bool" and typeData.Category ~= "Enum" and typeData.Category ~= "Class" and
            typeName ~= "BrickColor"
    end

    Properties.DisplayEnumDropdown = function(entryIndex)
        local context = Properties.EnumContext
        if not context then
            context = Lib.ContextMenu.new()
            context.Iconless = true
            context.MaxHeight = 200
            context.ReverseYOffset = 22
            Properties.EnumDropdown = context
            Properties.EnumContext = context
        end

        if not inputProp or inputProp.ValueType.Category ~= "Enum" then
            return
        end
        local prop = inputProp

        local entry = propEntries[entryIndex]
        local valueFrame = entry.GuiElems.ValueFrame

        local enum = Enum[prop.ValueType.Name]
        if not enum then
            return
        end

        local sorted = {}
        for _, enumIt in next, enum:GetEnumItems() do
            sorted[#sorted + 1] = enumIt
        end
        table.sort(
            sorted,
            function(a, b)
                return a.Name < b.Name
            end
        )

        context:Clear()

        local function onClick(name)
            if prop ~= inputProp then
                return
            end
            local enumItem = enum[name]
            inputProp = nil
            Properties.SetProp(prop, enumItem)
        end

        for i = 1, #sorted do
            local enumItem = sorted[i]
            context:Add({Name = enumItem.Name, OnClick = onClick})
        end

        context.Width = valueFrame.AbsoluteSize.X
        context:Show(valueFrame.AbsolutePosition.X, valueFrame.AbsolutePosition.Y + 22)
    end

    Properties.DisplayBrickColorEditor = function(prop, entryIndex, col)
        local editor = Properties.BrickColorEditor
        if not editor then
            editor = Lib.BrickColorPicker.new()
            editor.Gui.DisplayOrder = Main.DisplayOrders.Menu
            editor.ReverseYOffset = 22

            Main.Connect(editor.OnSelect,
                function(col)
                    if not editor.CurrentProp or editor.CurrentProp.ValueType.Name ~= "BrickColor" then
                        return
                    end
                    if editor.CurrentProp == inputProp then
                        inputProp = nil
                    end
                    Properties.SetProp(editor.CurrentProp, BrickColor.new(col))
                end
            )

            Main.Connect(editor.OnMoreColors,
                function()
                    editor:Close()
                    if
                        editor.CurrentProp and editor.CurrentProp.Class == "BasePart" and
                            editor.CurrentProp.Name == "BrickColor"
                     then
                        local colorProp = Properties.MakeSubProp(editor.CurrentProp, "", {Name = "Color3"})
                        colorProp.Name = "Color"
                        colorProp.SubName = nil
                        colorProp.ValueType = {Name = "Color3", Category = "Datatype"}
                        Properties.DisplayColorEditor(colorProp, editor.SavedColor.Color)
                    else
                        local colProp
                        for i, v in API.Classes.BasePart.Properties do
                            if v.Name == "Color" then
                                colProp = v
                                break
                            end
                        end
                        Properties.DisplayColorEditor(colProp, editor.SavedColor.Color)
                    end
                end
            )

            Properties.BrickColorEditor = editor
        end

        local entry = propEntries[entryIndex]
        local valueFrame = entry.GuiElems.ValueFrame

        editor.CurrentProp = prop
        editor.SavedColor = col
        if prop and prop.Class == "BasePart" and prop.Name == "BrickColor" then
            editor:SetMoreColorsVisible(true)
        else
            editor:SetMoreColorsVisible(false)
        end
        editor:Show(valueFrame.AbsolutePosition.X, valueFrame.AbsolutePosition.Y + 22)
    end

    Properties.DisplayColorEditor = function(prop, col)
        local editor = Properties.ColorEditor
        if not editor then
            editor = Lib.ColorPicker.new()
            Main.Connect(editor.OnSelect,
                function(col)
                    if not editor.CurrentProp then
                        return
                    end
                    local typeName = editor.CurrentProp.ValueType.Name
                    if typeName ~= "Color3" and typeName ~= "BrickColor" then
                        return
                    end

                    local colVal = (typeName == "Color3" and col or BrickColor.new(col))
                    if editor.CurrentProp == inputProp then
                        inputProp = nil
                    end
                    Properties.SetProp(editor.CurrentProp, colVal)
                end
            )
            Properties.ColorEditor = editor
        end

        editor.CurrentProp = prop
        if col then
            editor:SetColor(col)
        else
            local firstVal = Properties.GetFirstPropVal(prop)
            if firstVal then
                editor:SetColor(firstVal)
            end
        end
        editor:Show()
    end

    Properties.DisplayNumberSequenceEditor = function(prop, seq)
        local editor = Properties.NumberSequenceEditor
        if not editor then
            editor = Lib.NumberSequenceEditor.new()
            Main.Connect(editor.OnSelect,
                function(val)
                    if not editor.CurrentProp or editor.CurrentProp.ValueType.Name ~= "NumberSequence" then
                        return
                    end
                    if editor.CurrentProp == inputProp then
                        inputProp = nil
                    end
                    Properties.SetProp(editor.CurrentProp, val)
                end
            )
            Properties.NumberSequenceEditor = editor
        end

        editor.CurrentProp = prop
        if seq then
            editor:SetSequence(seq)
        else
            local firstVal = Properties.GetFirstPropVal(prop)
            if firstVal then
                editor:SetSequence(firstVal)
            end
        end
        editor:Show()
    end

    Properties.DisplayColorSequenceEditor = function(prop, seq)
        local editor = Properties.ColorSequenceEditor
        if not editor then
            editor = Lib.ColorSequenceEditor.new()
            Main.Connect(editor.OnSelect,
                function(val)
                    if not editor.CurrentProp or editor.CurrentProp.ValueType.Name ~= "ColorSequence" then
                        return
                    end
                    if editor.CurrentProp == inputProp then
                        inputProp = nil
                    end
                    Properties.SetProp(editor.CurrentProp, val)
                end
            )
            Properties.ColorSequenceEditor = editor
        end

        editor.CurrentProp = prop
        if seq then
            editor:SetSequence(seq)
        else
            local firstVal = Properties.GetFirstPropVal(prop)
            if firstVal then
                editor:SetSequence(firstVal)
            end
        end
        editor:Show()
    end

    Properties.GetFirstPropVal = function(prop)
        local first = Properties.FindFirstObjWhichIsA(prop.Class)
        if first then
            return Properties.GetPropVal(prop, first)
        end
    end

    Properties.GetPropVal = function(prop, obj)
        if prop.MultiType then
            return "<Multiple Types>"
        end
        if prop.IsTag then
            if not collectionService then
                return false
            end
            local tagName = prop.TagName
            if obj then
                local okHas, hasTag = pcall(collectionService.HasTag, collectionService, obj, tagName)
                return okHas and hasTag or false
            end
            local selected = getSelectedObjects()
            for i = 1, #selected do
                local okHas, hasTag = pcall(collectionService.HasTag, collectionService, selected[i], tagName)
                if okHas and hasTag then
                    return true
                end
            end
            return false
        end
        if not obj then
            return
        end

        local propVal
        if prop.IsAttribute then
            propVal = getAttribute(obj, prop.AttributeName)
            if propVal == nil then
                return nil
            end

            local typ = typeof(propVal)
            local currentType = Properties.TypeNameConvert[typ] or typ
            if prop.RootType then
                if prop.RootType.Name ~= currentType then
                    return nil
                end
            elseif prop.ValueType.Name ~= currentType then
                return nil
            end
        elseif prop.IsHiddenProperty then
            if not getHiddenProperty then
                return nil
            end
            local ok, value = pcall(getHiddenProperty, obj, prop.Name)
            if not ok then
                return nil
            end
            propVal = value
        else
            propVal = obj[prop.Name]
        end
        if prop.SubName then
            local indexes = string.split(prop.SubName, ".")
            for i = 1, #indexes do
                local indexName = indexes[i]
                if #indexName > 0 and propVal then
                    propVal = propVal[indexName]
                end
            end
        end

        return propVal
    end

    Properties.SelectObject = function(obj)
        if inputProp and inputProp.ValueType.Category == "Class" then
            local prop = inputProp
            inputProp = nil

            if isa(obj, prop.ValueType.Name) then
                Properties.SetProp(prop, obj)
            else
                Properties.Refresh()
            end

            return true
        end

        return false
    end

    Properties.DisplayProp = function(prop, entryIndex)
        local propName = prop.Name
        local typeData = prop.ValueType
        local typeName = typeData.Name
        local tags = prop.Tags
        local gName = prop.Class .. "." .. prop.Name .. (prop.SubName or "")
        local propObj = autoUpdateObjs[gName]
        local entryData = propEntries[entryIndex]
        local UDim2 = UDim2

        local guiElems = entryData.GuiElems
        local valueFrame = guiElems.ValueFrame
        local valueBox = guiElems.ValueBox
        local colorButton = guiElems.ColorButton
        local colorPreview = guiElems.ColorPreview
        local gradient = guiElems.Gradient
        local enumArrow = guiElems.EnumArrow
        local checkbox = guiElems.Checkbox
        local rightButton = guiElems.RightButton
        local soundPreview = guiElems.SoundPreview

        local propVal = Properties.GetPropVal(prop, propObj)
        local inputFullName = inputProp and (inputProp.Class .. "." .. inputProp.Name .. (inputProp.SubName or ""))

        local offset = 4
        local endOffset = 6

        if (typeName == "Color3" or typeName == "BrickColor" or typeName == "ColorSequence") then
            colorButton.Visible = true
            enumArrow.Visible = false
            if propVal then
                gradient.Color =
                    (typeName == "Color3" and ColorSequence.new(propVal)) or
                    (typeName == "BrickColor" and ColorSequence.new(propVal.Color)) or
                    propVal
            else
                gradient.Color = ColorSequence.new(Color3.new(1, 1, 1))
            end
            colorPreview.BorderColor3 = (typeName == "ColorSequence" and Color3.new(1, 1, 1) or Color3.new(0, 0, 0))
            offset = 22
            endOffset = 24 + (typeName == "ColorSequence" and 20 or 0)
        elseif typeData.Category == "Enum" then
            colorButton.Visible = false
            enumArrow.Visible = not hiddenPropReadOnly(prop)
            endOffset = 22
        elseif (gName == inputFullName and typeData.Category == "Class") or typeName == "NumberSequence" then
            colorButton.Visible = false
            enumArrow.Visible = false
            endOffset = 26
        else
            colorButton.Visible = false
            enumArrow.Visible = false
        end

        valueBox.Position = UDim2.new(0, offset, 0, 0)
        valueBox.Size = UDim2.new(1, -endOffset, 1, 0)

        if inputFullName == gName and typeData.Category == "Class" then
            Main.MiscIcons:DisplayByKey(guiElems.RightButtonIcon, "Delete")
            guiElems.RightButtonIcon.Visible = true
            rightButton.Text = ""
            rightButton.Visible = true
        elseif typeName == "NumberSequence" or typeName == "ColorSequence" then
            guiElems.RightButtonIcon.Visible = false
            rightButton.Text = "..."
            rightButton.Visible = true
        else
            rightButton.Visible = false
        end

        if typeName == "bool" or typeName == "PhysicalProperties" then
            valueBox.Visible = false
            checkbox.Visible = true
            soundPreview.Visible = false
            checkboxes[entryIndex].Disabled = hiddenPropReadOnly(prop)
            if typeName == "PhysicalProperties" and autoUpdateObjs[gName] then
                checkboxes[entryIndex]:SetState(propVal and true or false)
            else
                checkboxes[entryIndex]:SetState(propVal)
            end
        elseif typeName == "SoundPlayer" then
            valueBox.Visible = false
            checkbox.Visible = false
            soundPreview.Visible = true
            local playing = Properties.PreviewSound and Properties.PreviewSound.Playing
            Main.MiscIcons:DisplayByKey(soundPreview.ControlButton.Icon, playing and "Pause" or "Play")
        else
            valueBox.Visible = true
            checkbox.Visible = false
            soundPreview.Visible = false

            if propVal ~= nil then
                if typeName == "Color3" then
                    valueBox.Text = "[" .. Lib.ColorToBytes(propVal) .. "]"
                elseif typeData.Category == "Enum" then
                    valueBox.Text = propVal.Name
                elseif Properties.RoundableTypes[typeName] and Settings.Properties.NumberRounding then
                    local rawStr = Properties.ValueToString(prop, propVal)
                    valueBox.Text =
                        rawStr:gsub(
                        "-?%d+%.%d+",
                        function(num)
                            return tostring(tonumber(("%." .. Settings.Properties.NumberRounding .. "f"):format(num)))
                        end
                    )
                else
                    valueBox.Text = Properties.ValueToString(prop, propVal)
                end
            else
                valueBox.Text = ""
            end

            valueBox.TextColor3 = hiddenPropReadOnly(prop) and Settings.Theme.PlaceholderText or Settings.Theme.Text
        end
    end

    local function hiddenPollValuesEqual(a, b)
        if a == b then
            return true
        end
        local typeA, typeB = typeof(a), typeof(b)
        if typeA ~= typeB or typeA == "Instance" or typeA == "table" then
            return false
        end
        local okA, strA = pcall(tostring, a)
        local okB, strB = pcall(tostring, b)
        return okA and okB and strA == strB
    end

    local function findBulkHiddenValue(hidden, propName)
        if type(hidden) ~= "table" then
            return false, nil
        end
        local direct = rawget(hidden, propName)
        if direct ~= nil then
            return true, direct
        end
        for key, value in hidden do
            if key == propName then
                return true, value
            elseif type(value) == "string" and value == propName then
                return true, nil
            elseif type(value) == "table" and value.Name == propName then
                return true, value.Value
            end
        end
        return false, nil
    end

    local function hiddenPollCanRun(rows)
        local sList = Explorer and Explorer.Selection and Explorer.Selection.List
        if not hiddenExpanded or not sList or #sList == 0 or not rows or #rows == 0 or not window then
            return false
        end
        local okVisible, visible = pcall(window.IsContentVisible, window)
        return okVisible and visible == true
    end

    local function updateHiddenPoller()
        hiddenPollToken = hiddenPollToken + 1
        local token = hiddenPollToken
        local rows = hiddenPollRows
        if not hiddenPollCanRun(rows) then
            return
        end

        task.spawn(function()
            local snapshots, seen = {}, {}
            while token == hiddenPollToken and hiddenPollRows == rows and hiddenPollCanRun(rows) do
                local bulkCache = {}
                for rowIndex = 1, #rows do
                    if token ~= hiddenPollToken or hiddenPollRows ~= rows then
                        break
                    end

                    local row = rows[rowIndex]
                    local prop, obj = row.Prop, row.Obj
                    local found, value = false, nil

                    if prop and obj then
                        if hasDirectHiddenGetter then
                            local okValue, hiddenValue = pcall(getHiddenProperty, obj, prop.Name)
                            found, value = okValue, hiddenValue
                        elseif type(getHiddenProperties) == "function" then
                            local hidden = bulkCache[obj]
                            if hidden == nil then
                                hidden = getBulk(obj, getHiddenProperties)
                                bulkCache[obj] = hidden
                            end
                            if hidden then
                                found, value = findBulkHiddenValue(hidden, prop.Name)
                            end
                        end
                    end

                    local snapshot = found and (value == nil and HIDDEN_NIL or value) or HIDDEN_ABSENT
                    if seen[rowIndex] and not hiddenPollValuesEqual(snapshots[rowIndex], snapshot) then
                        local currentObj = autoUpdateObjs[row.FullName]
                        if currentObj and propEntries[row.EntryIndex] then
                            pcall(Properties.DisplayProp, prop, row.EntryIndex)
                        end
                    end
                    snapshots[rowIndex] = snapshot
                    seen[rowIndex] = true
                end
                task.wait(HIDDEN_POLL_INTERVAL)
            end
        end)
    end

    local rf = false
    local rq = false

    local function clrRow(i)
        local rc = rowCons[i]
        if rc then
            discArr(rc)
            rowCons[i] = nil
        end

        local chk = rowChk[i]
        if chk then
            pcall(
                function()
                    if chk.Destroy then
                        chk:Destroy()
                    elseif chk.Gui then
                        chk.Gui:Destroy()
                    end
                end
            )
            rowChk[i] = nil
        end

        local ico = rowIco[i]
        if ico then
            pcall(
                function()
                    if Main and Main.MiscIcons and Main.MiscIcons.ReturnLabel then
                        Main.MiscIcons:ReturnLabel(ico)
                    else
                        ico:Destroy()
                    end
                end
            )
            rowIco[i] = nil
        end

        checkboxes[i] = nil
    end

    local function _doRefresh()
        local pf = propsFrame
        local pz = (pf and pf.AbsoluteSize) or Vector2.new(0, 0)
        local maxEntries = math.max(1, math.ceil((pz.Y > 0 and pz.Y or 1) / 23))
        local maxX = (pz.X > 0 and pz.X or 1)

        local valueWidth = math.max(Properties.MinInputWidth, maxX - Properties.ViewWidth)
        local inputPropVisible = false
        local UDim2 = UDim2
        local stringSplit = string.split
        local scaleType = Settings.Properties.ScaleType
        local nextHiddenPollRows = {}

        for i = 1, #propCons do
            local c = propCons[i]
            if c then
                pcall(
                    function()
                        c:Disconnect()
                    end
                )
            end
            propCons[i] = nil
        end

        if Properties.FullNameFrame then
            Properties.FullNameFrame.Visible = false
        end
        if Properties.FullNameFrameAttach then
            Properties.FullNameFrameAttach.Disable()
        end

        for i = 1, maxEntries do
            local entryData = propEntries[i]
            if not entryData then
                entryData = Properties.NewPropEntry(i)
                propEntries[i] = entryData
            end

            local entry = entryData.Gui
            local guiElems = entryData.GuiElems
            local nameFrame = guiElems.NameFrame
            local propNameLabel = guiElems.PropName
            local valueFrame = guiElems.ValueFrame
            local expand = guiElems.Expand
            local valueBox = guiElems.ValueBox
            local propNameBox = guiElems.PropName
            local editAttributeButton = guiElems.EditAttributeButton
            local toggleAttributes = guiElems.ToggleAttributes

            local prop = viewList[i + Properties.Index]
            if prop then
                local entryXOffset = (scaleType == 0 and scrollH.Index or 0)
                entry.Visible = true
                entry.Position = UDim2.new(0, -entryXOffset, 0, entry.Position.Y.Offset)
                entry.Size =
                    UDim2.new(
                    scaleType == 0 and 0 or 1,
                    scaleType == 0 and Properties.ViewWidth + valueWidth or 0,
                    0,
                    22
                )

                if prop.SpecialRow then
                    if prop.SpecialRow == "AddAttribute" or prop.SpecialRow == "AddTag" then
                        nameFrame.Visible = false
                        valueFrame.Visible = false
                        guiElems.RowButton.Visible = true
                        guiElems.RowButton.Text = (prop.SpecialRow == "AddTag") and "Add Tag" or "Add Attribute"
                    end
                else
                    nameFrame.Visible = true
                    guiElems.RowButton.Visible = false

                    local depth = Properties.EntryIndent * (prop.Depth or 1)
                    local leftOffset = depth + Properties.EntryOffset
                    nameFrame.Position = UDim2.new(0, leftOffset, 0, 0)
                    propNameLabel.Size = UDim2.new(1, -2 - (scaleType == 0 and 0 or 6), 1, 0)

                    local gName =
                        (prop.CategoryName and "CAT_" .. prop.CategoryName) or
                        prop.Class .. "." .. prop.Name .. (prop.SubName or "")

                    if prop.CategoryName then
                        entry.BackgroundColor3 = Settings.Theme.Main1
                        valueFrame.Visible = false

                        propNameBox.Text = prop.CategoryName
                        propNameBox.Font = Enum.Font.SourceSansBold
                        expand.Visible = true
                        propNameBox.TextColor3 = Settings.Theme.Text
                        nameFrame.BackgroundTransparency = 1
                        nameFrame.Size = UDim2.new(1, 0, 1, 0)
                        editAttributeButton.Visible = false

                        local showingAttrs = Settings.Properties.ShowAttributes
                        toggleAttributes.Position = UDim2.new(1, -85 - leftOffset, 0, 0)
                        toggleAttributes.Text = (showingAttrs and "[Setting: ON]" or "[Setting: OFF]")
                        toggleAttributes.TextColor3 = Settings.Theme.Text
                        toggleAttributes.Visible = (prop.CategoryName == "Attributes")
                    else
                        local propName = prop.Name
                        local typeData = prop.ValueType
                        local typeName = typeData.Name
                        local tags = prop.Tags
                        local propObj = autoUpdateObjs[gName]

                        local attributeOffset = ((prop.IsAttribute or prop.IsTag) and 20 or 0)
                        editAttributeButton.Visible = ((prop.IsAttribute and not prop.RootType) or prop.IsTag) and true or false
                        toggleAttributes.Visible = false

                        if scaleType == 0 then
                            nameFrame.Size = UDim2.new(0, Properties.ViewWidth - leftOffset - 1, 1, 0)
                            valueFrame.Position = UDim2.new(0, Properties.ViewWidth, 0, 0)
                            valueFrame.Size = UDim2.new(0, valueWidth - attributeOffset, 1, 0)
                        else
                            nameFrame.Size = UDim2.new(0.5, -leftOffset - 1, 1, 0)
                            valueFrame.Position = UDim2.new(0.5, 0, 0, 0)
                            valueFrame.Size = UDim2.new(0.5, -attributeOffset, 1, 0)
                        end

                        local nameArr = stringSplit(gName, ".")
                        propNameBox.Text = prop.DisplayName or nameArr[#nameArr]
                        propNameBox.Font = Enum.Font.SourceSans
                        entry.BackgroundColor3 = Settings.Theme.Main2
                        valueFrame.Visible = true

                        expand.Visible =
                            typeData.Category == "DataType" and Properties.ExpandableTypes[typeName] or
                            Properties.ExpandableProps[gName]
                        propNameBox.TextColor3 = hiddenPropReadOnly(prop) and Settings.Theme.PlaceholderText or Settings.Theme.Text

                        Properties.DisplayProp(prop, i)
                        if prop.IsHiddenProperty then
                            local pollObj = propObj or Properties.FindFirstObjWhichIsA(prop.Class)
                            if pollObj then
                                nextHiddenPollRows[#nextHiddenPollRows + 1] = {
                                    Prop = prop,
                                    EntryIndex = i,
                                    Obj = pollObj,
                                    FullName = gName
                                }
                            end
                        end
                        if propObj then
                            if prop.IsAttribute then
                                propCons[#propCons + 1] =
                                    Main.Connect(getAttributeChangedSignal(propObj, prop.AttributeName),
                                    function()
                                        Properties.DisplayProp(prop, i)
                                    end
                                )
                            elseif not prop.IsHiddenProperty then
                                propCons[#propCons + 1] =
                                    Main.Connect(getPropChangedSignal(propObj, propName),
                                    function()
                                        Properties.DisplayProp(prop, i)
                                    end
                                )
                            end
                        end

                        local beforeVisible = valueBox.Visible
                        local inputFullName =
                            inputProp and (inputProp.Class .. "." .. inputProp.Name .. (inputProp.SubName or ""))
                        if gName == inputFullName then
                            nameFrame.BackgroundColor3 = Settings.Theme.ListSelection
                            nameFrame.BackgroundTransparency = 0
                            if typeData.Category == "Class" or typeData.Category == "Enum" or typeName == "BrickColor" then
                                valueFrame.BackgroundColor3 = Settings.Theme.TextBox
                                valueFrame.BackgroundTransparency = 0
                                valueBox.Visible = true
                            else
                                inputPropVisible = true
                                local scale = (scaleType == 0 and 0 or 0.5)
                                local offset = (scaleType == 0 and Properties.ViewWidth - scrollH.Index or 0)
                                local endOffset = 0

                                if typeName == "Color3" or typeName == "ColorSequence" then
                                    offset = offset + 22
                                end

                                if typeName == "NumberSequence" or typeName == "ColorSequence" then
                                    endOffset = 20
                                end

                                inputBox.Position = UDim2.new(scale, offset, 0, entry.Position.Y.Offset)
                                inputBox.Size = UDim2.new(1 - scale, -offset - endOffset - attributeOffset, 0, 22)
                                inputBox.Visible = true
                                valueBox.Visible = false
                            end
                        else
                            nameFrame.BackgroundColor3 = Settings.Theme.Main1
                            nameFrame.BackgroundTransparency = 1
                            valueFrame.BackgroundColor3 = Settings.Theme.Main1
                            valueFrame.BackgroundTransparency = 1
                            valueBox.Visible = beforeVisible
                        end

                        if
                            prop.CategoryName or Properties.ExpandableTypes[prop.ValueType and prop.ValueType.Name] or
                                Properties.ExpandableProps[gName]
                         then
                            if Lib.CheckMouseInGui(expand) then
                                Main.MiscIcons:DisplayByKey(
                                    expand.Icon,
                                    expanded[gName] and "Collapse_Over" or "Expand_Over"
                                )
                            else
                                Main.MiscIcons:DisplayByKey(expand.Icon, expanded[gName] and "Collapse" or "Expand")
                            end
                            expand.Visible = true
                        else
                            expand.Visible = false
                        end
                    end
                end
                entry.Visible = true
            else
                entry.Visible = false
            end
        end

        if not inputPropVisible then
            inputBox.Visible = false
        end

        for i = maxEntries + 1, #propEntries do
            clrRow(i)
            pcall(
                function()
                    propEntries[i].Gui:Destroy()
                end
            )
            propEntries[i] = nil
        end

        hiddenPollRows = nextHiddenPollRows
        updateHiddenPoller()
    end

    Properties.Refresh = function()
        if Main.__DexExiting or not window or not window:IsContentVisible() then return end
        if rf then
            rq = true
            return
        end
        rf = true
        local ok, err = pcall(_doRefresh)
        rf = false
        if not ok then warn(tostring(err)) end
        if rq then
            rq = false
            task.defer(Properties.Refresh)
        end
    end

    Properties.SetProp = function(prop, val, noupdate, prevAttribute)
        if prop.IsTag then
            return
        end
        local sList = Explorer.Selection.List
        local propName = prop.Name
        local subName = prop.SubName
        local propClass = prop.Class
        local typeData = prop.ValueType
        local typeName = typeData.Name
        local attributeName = prop.AttributeName
        local rootTypeData = prop.RootType
        local rootTypeName = rootTypeData and rootTypeData.Name
        local Vector3 = Vector3

        for i = 1, #sList do
            local node = sList[i]
            local obj = node.Obj

            if isa(obj, propClass) then
                pcall(
                    function()
                        local setVal = val
                        local root
                        if prop.IsAttribute then
                            root = getAttribute(obj, attributeName)
                        elseif prop.IsHiddenProperty then
                            if not getHiddenProperty then
                                return
                            end
                            local ok, hiddenRoot = pcall(getHiddenProperty, obj, propName)
                            if not ok then
                                return
                            end
                            root = hiddenRoot
                        else
                            root = obj[propName]
                        end

                        if prevAttribute then
                            if prevAttribute.ValueType.Name == typeName then
                                setVal = getAttribute(obj, prevAttribute.AttributeName) or setVal
                            end
                            setAttribute(obj, prevAttribute.AttributeName, nil)
                        end

                        if rootTypeName then
                            if rootTypeName == "Vector2" then
                                setVal =
                                    Vector2.new(
                                    (subName == ".X" and setVal) or root.X,
                                    (subName == ".Y" and setVal) or root.Y
                                )
                            elseif rootTypeName == "Vector3" then
                                setVal =
                                    Vector3.new(
                                    (subName == ".X" and setVal) or root.X,
                                    (subName == ".Y" and setVal) or root.Y,
                                    (subName == ".Z" and setVal) or root.Z
                                )
                            elseif rootTypeName == "UDim" then
                                setVal =
                                    UDim.new(
                                    (subName == ".Scale" and setVal) or root.Scale,
                                    (subName == ".Offset" and setVal) or root.Offset
                                )
                            elseif rootTypeName == "UDim2" then
                                local rootX, rootY = root.X, root.Y
                                local X_UDim =
                                    (subName == ".X" and setVal) or
                                    UDim.new(
                                        (subName == ".X.Scale" and setVal) or rootX.Scale,
                                        (subName == ".X.Offset" and setVal) or rootX.Offset
                                    )
                                local Y_UDim =
                                    (subName == ".Y" and setVal) or
                                    UDim.new(
                                        (subName == ".Y.Scale" and setVal) or rootY.Scale,
                                        (subName == ".Y.Offset" and setVal) or rootY.Offset
                                    )
                                setVal = UDim2.new(X_UDim, Y_UDim)
                            elseif rootTypeName == "CFrame" then
                                local rootPos, rootRight, rootUp, rootLook =
                                    root.Position,
                                    root.RightVector,
                                    root.UpVector,
                                    root.LookVector
                                local pos =
                                    (subName == ".Position" and setVal) or
                                    Vector3.new(
                                        (subName == ".Position.X" and setVal) or rootPos.X,
                                        (subName == ".Position.Y" and setVal) or rootPos.Y,
                                        (subName == ".Position.Z" and setVal) or rootPos.Z
                                    )
                                local rightV =
                                    (subName == ".RightVector" and setVal) or
                                    Vector3.new(
                                        (subName == ".RightVector.X" and setVal) or rootRight.X,
                                        (subName == ".RightVector.Y" and setVal) or rootRight.Y,
                                        (subName == ".RightVector.Z" and setVal) or rootRight.Z
                                    )
                                local upV =
                                    (subName == ".UpVector" and setVal) or
                                    Vector3.new(
                                        (subName == ".UpVector.X" and setVal) or rootUp.X,
                                        (subName == ".UpVector.Y" and setVal) or rootUp.Y,
                                        (subName == ".UpVector.Z" and setVal) or rootUp.Z
                                    )
                                local lookV =
                                    (subName == ".LookVector" and setVal) or
                                    Vector3.new(
                                        (subName == ".LookVector.X" and setVal) or rootLook.X,
                                        (subName == ".LookVector.Y" and setVal) or rootLook.Y,
                                        (subName == ".LookVector.Z" and setVal) or rootLook.Z
                                    )
                                setVal = CFrame.fromMatrix(pos, rightV, upV, -lookV)
                            elseif rootTypeName == "Rect" then
                                local rootMin, rootMax = root.Min, root.Max
                                local min =
                                    Vector2.new(
                                    (subName == ".Min.X" and setVal) or rootMin.X,
                                    (subName == ".Min.Y" and setVal) or rootMin.Y
                                )
                                local max =
                                    Vector2.new(
                                    (subName == ".Max.X" and setVal) or rootMax.X,
                                    (subName == ".Max.Y" and setVal) or rootMax.Y
                                )
                                setVal = Rect.new(min, max)
                            elseif rootTypeName == "PhysicalProperties" then
                                local rootProps = PhysicalProperties.new(obj.Material)
                                local density =
                                    (subName == ".Density" and setVal) or (root and root.Density) or rootProps.Density
                                local friction =
                                    (subName == ".Friction" and setVal) or (root and root.Friction) or
                                    rootProps.Friction
                                local elasticity =
                                    (subName == ".Elasticity" and setVal) or (root and root.Elasticity) or
                                    rootProps.Elasticity
                                local frictionWeight =
                                    (subName == ".FrictionWeight" and setVal) or (root and root.FrictionWeight) or
                                    rootProps.FrictionWeight
                                local elasticityWeight =
                                    (subName == ".ElasticityWeight" and setVal) or (root and root.ElasticityWeight) or
                                    rootProps.ElasticityWeight
                                setVal =
                                    PhysicalProperties.new(
                                    density,
                                    friction,
                                    elasticity,
                                    frictionWeight,
                                    elasticityWeight
                                )
                            elseif rootTypeName == "Ray" then
                                local rootOrigin, rootDirection = root.Origin, root.Direction
                                local origin =
                                    (subName == ".Origin" and setVal) or
                                    Vector3.new(
                                        (subName == ".Origin.X" and setVal) or rootOrigin.X,
                                        (subName == ".Origin.Y" and setVal) or rootOrigin.Y,
                                        (subName == ".Origin.Z" and setVal) or rootOrigin.Z
                                    )
                                local direction =
                                    (subName == ".Direction" and setVal) or
                                    Vector3.new(
                                        (subName == ".Direction.X" and setVal) or rootDirection.X,
                                        (subName == ".Direction.Y" and setVal) or rootDirection.Y,
                                        (subName == ".Direction.Z" and setVal) or rootDirection.Z
                                    )
                                setVal = Ray.new(origin, direction)
                            elseif rootTypeName == "Faces" then
                                local faces = {}
                                local faceList = {"Back", "Bottom", "Front", "Left", "Right", "Top"}
                                for _, face in faceList do
                                    local v
                                    if subName == "." .. face then
                                        v = setVal
                                    else
                                        v = root[face]
                                    end
                                    if v then
                                        faces[#faces + 1] = Enum.NormalId[face]
                                    end
                                end
                                setVal = Faces.new(unpack(faces))
                            elseif rootTypeName == "Axes" then
                                local axes = {}
                                local axesList = {"X", "Y", "Z"}
                                for _, axe in axesList do
                                    local v
                                    if subName == "." .. axe then
                                        v = setVal
                                    else
                                        v = root[axe]
                                    end
                                    if v then
                                        axes[#axes + 1] = Enum.Axis[axe]
                                    end
                                end
                                setVal = Axes.new(unpack(axes))
                            elseif rootTypeName == "NumberRange" then
                                setVal =
                                    NumberRange.new(
                                    subName == ".Min" and setVal or root.Min,
                                    subName == ".Max" and setVal or root.Max
                                )
                            end
                        end

                        if typeName == "PhysicalProperties" and setVal then
                            setVal = root or PhysicalProperties.new(obj.Material)
                        end

                        if prop.IsAttribute then
                            setAttribute(obj, attributeName, setVal)
                        elseif prop.IsHiddenProperty then
                            if setHiddenProperty then
                                setHiddenProperty(obj, propName, setVal)
                                bulkCache[obj] = nil
                            end
                        else
                            obj[propName] = setVal
                        end
                    end
                )
            end
        end

        if not noupdate then
            Properties.ComputeConflicts(prop)
        end
    end

    Properties.InitInputBox = function()
        inputBox =
            create(
            {
                {
                    1,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.14901961386204, 0.14901961386204, 0.14901961386204),
                        BorderSizePixel = 0,
                        Name = "InputBox",
                        Size = UDim2.new(0, 200, 0, 22),
                        Visible = false,
                        ZIndex = 2
                    }
                },
                {
                    2,
                    "TextBox",
                    {
                        BackgroundColor3 = Color3.new(0.17647059261799, 0.17647059261799, 0.17647059261799),
                        BackgroundTransparency = 1,
                        BorderColor3 = Color3.new(0.062745101749897, 0.51764708757401, 1),
                        BorderSizePixel = 0,
                        ClearTextOnFocus = false,
                        Font = 3,
                        Parent = {1},
                        PlaceholderColor3 = Color3.new(0.69803923368454, 0.69803923368454, 0.69803923368454),
                        Position = UDim2.new(0, 3, 0, 0),
                        Size = UDim2.new(1, -6, 1, 0),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextXAlignment = 0,
                        ZIndex = 2
                    }
                }
            }
        )
        inputTextBox = inputBox.TextBox
        inputBox.BackgroundColor3 = Settings.Theme.TextBox
        inputBox.Parent = Properties.Window.GuiElems.Content.List

        addWinCon(
            Main.Connect(inputTextBox.FocusLost,
                function()
                    if not inputProp then
                        return
                    end

                    local prop = inputProp
                    inputProp = nil
                    local val = Properties.StringToValue(prop, inputTextBox.Text)
                    if val then
                        Properties.SetProp(prop, val)
                    else
                        Properties.Refresh()
                    end
                end
            )
        )

        addWinCon(
            Main.Connect(inputTextBox.Focused,
                function()
                    inputTextBox.SelectionStart = 1
                    inputTextBox.CursorPosition = #inputTextBox.Text + 1
                end
            )
        )

        Lib.ViewportTextBox.convert(inputTextBox)
    end

    Properties.ApplySettings = function()
        local clearOnFocus = Settings and Settings.Properties and Settings.Properties.ClearOnFocus == true
        if inputTextBox then
            inputTextBox.ClearTextOnFocus = clearOnFocus
        end
        if toolBar and toolBar:FindFirstChild("SearchFrame") and toolBar.SearchFrame:FindFirstChild("SearchBox") then
            toolBar.SearchFrame.SearchBox.ClearTextOnFocus = clearOnFocus
        end
    end

    Properties.SetInputProp = function(prop, entryIndex, special)
        local typeData = prop.ValueType
        local typeName = typeData.Name
        local fullName = prop.Class .. "." .. prop.Name .. (prop.SubName or "")
        local propObj = autoUpdateObjs[fullName]
        local propVal = Properties.GetPropVal(prop, propObj)

        if hiddenPropReadOnly(prop) then
            return
        end

        inputProp = prop
        if special then
            if special == "color" then
                if typeName == "Color3" then
                    inputTextBox.Text = propVal and Properties.ValueToString(prop, propVal) or ""
                    Properties.DisplayColorEditor(prop, propVal)
                elseif typeName == "BrickColor" then
                    Properties.DisplayBrickColorEditor(prop, entryIndex, propVal)
                elseif typeName == "ColorSequence" then
                    inputTextBox.Text = propVal and Properties.ValueToString(prop, propVal) or ""
                    Properties.DisplayColorSequenceEditor(prop, propVal)
                end
            elseif special == "right" then
                if typeName == "NumberSequence" then
                    inputTextBox.Text = propVal and Properties.ValueToString(prop, propVal) or ""
                    Properties.DisplayNumberSequenceEditor(prop, propVal)
                elseif typeName == "ColorSequence" then
                    inputTextBox.Text = propVal and Properties.ValueToString(prop, propVal) or ""
                    Properties.DisplayColorSequenceEditor(prop, propVal)
                end
            end
        else
            if Properties.IsTextEditable(prop) then
                inputTextBox.Text = propVal and Properties.ValueToString(prop, propVal) or ""
                inputTextBox:CaptureFocus()
            elseif typeData.Category == "Enum" then
                Properties.DisplayEnumDropdown(entryIndex)
            elseif typeName == "BrickColor" then
                Properties.DisplayBrickColorEditor(prop, entryIndex, propVal)
            end
        end
        Properties.Refresh()
    end

    Properties.InitSearch = function()
        local searchBox = Properties.GuiElems.ToolBar.SearchFrame.SearchBox
        Lib.ViewportTextBox.convert(searchBox)
        addWinCon(
            Main.Connect(searchBox:GetPropertyChangedSignal("Text"),
                function()
                    Properties.SearchText = searchBox.Text
                    Properties.Update()
                    Properties.Refresh()
                end
            )
        )
    end

    Properties.InitEntryStuff = function()
        Properties.EntryTemplate =
            create(
            {
                {
                    1,
                    "TextButton",
                    {
                        AutoButtonColor = false,
                        BackgroundColor3 = Color3.new(0.17647059261799, 0.17647059261799, 0.17647059261799),
                        BorderColor3 = Color3.new(0.1294117718935, 0.1294117718935, 0.1294117718935),
                        Font = 3,
                        Name = "Entry",
                        Position = UDim2.new(0, 1, 0, 1),
                        Size = UDim2.new(0, 250, 0, 22),
                        Text = "",
                        TextSize = 14
                    }
                },
                {
                    2,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.04313725605607, 0.35294118523598, 0.68627452850342),
                        BackgroundTransparency = 1,
                        BorderColor3 = Color3.new(0.33725491166115, 0.49019610881805, 0.73725491762161),
                        BorderSizePixel = 0,
                        Name = "NameFrame",
                        Parent = {1},
                        Position = UDim2.new(0, 20, 0, 0),
                        Size = UDim2.new(1, -40, 1, 0)
                    }
                },
                {
                    3,
                    "TextLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Font = 3,
                        Name = "PropName",
                        Parent = {2},
                        Position = UDim2.new(0, 2, 0, 0),
                        Size = UDim2.new(1, -2, 1, 0),
                        Text = "Anchored",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextTransparency = 0.10000000149012,
                        TextTruncate = 1,
                        TextXAlignment = 0
                    }
                },
                {
                    4,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,
                        Font = 3,
                        Name = "Expand",
                        Parent = {2},
                        Position = UDim2.new(0, -20, 0, 1),
                        Size = UDim2.new(0, 20, 0, 20),
                        Text = "",
                        TextSize = 14,
                        Visible = false
                    }
                },
                {
                    5,
                    "ImageLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Image = Main.ResolveAsset("rbxassetid://5642383285"),
                        ImageRectOffset = Vector2.new(144, 16),
                        ImageRectSize = Vector2.new(16, 16),
                        Name = "Icon",
                        Parent = {4},
                        Position = UDim2.new(0, 2, 0, 2),
                        ScaleType = 4,
                        Size = UDim2.new(0, 16, 0, 16)
                    }
                },
                {
                    6,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 4,
                        Name = "ToggleAttributes",
                        Parent = {2},
                        Position = UDim2.new(1, -85, 0, 0),
                        Size = UDim2.new(0, 85, 0, 22),
                        Text = "[SETTING: OFF]",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextTransparency = 0.10000000149012,
                        Visible = false
                    }
                },
                {
                    7,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.04313725605607, 0.35294118523598, 0.68627452850342),
                        BackgroundTransparency = 1,
                        BorderColor3 = Color3.new(0.33725491166115, 0.49019607901573, 0.73725491762161),
                        BorderSizePixel = 0,
                        Name = "ValueFrame",
                        Parent = {1},
                        Position = UDim2.new(1, -100, 0, 0),
                        Size = UDim2.new(0, 80, 1, 0)
                    }
                },
                {
                    8,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.14117647707462, 0.14117647707462, 0.14117647707462),
                        BorderColor3 = Color3.new(0.33725491166115, 0.49019610881805, 0.73725491762161),
                        BorderSizePixel = 0,
                        Name = "Line",
                        Parent = {7},
                        Position = UDim2.new(0, -1, 0, 0),
                        Size = UDim2.new(0, 1, 1, 0)
                    }
                },
                {
                    9,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "ColorButton",
                        Parent = {7},
                        Size = UDim2.new(0, 20, 0, 22),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        Visible = false
                    }
                },
                {
                    10,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BorderColor3 = Color3.new(0, 0, 0),
                        Name = "ColorPreview",
                        Parent = {9},
                        Position = UDim2.new(0, 5, 0, 6),
                        Size = UDim2.new(0, 10, 0, 10)
                    }
                },
                {11, "UIGradient", {Parent = {10}}},
                {
                    12,
                    "Frame",
                    {
                        BackgroundTransparency = 1,
                        Name = "EnumArrow",
                        Parent = {7},
                        Position = UDim2.new(1, -16, 0, 3),
                        Size = UDim2.new(0, 16, 0, 16),
                        Visible = false
                    }
                },
                {
                    13,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.86274510622025, 0.86274510622025, 0.86274510622025),
                        BorderSizePixel = 0,
                        Parent = {12},
                        Position = UDim2.new(0, 8, 0, 9),
                        Size = UDim2.new(0, 1, 0, 1)
                    }
                },
                {
                    14,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.86274510622025, 0.86274510622025, 0.86274510622025),
                        BorderSizePixel = 0,
                        Parent = {12},
                        Position = UDim2.new(0, 7, 0, 8),
                        Size = UDim2.new(0, 3, 0, 1)
                    }
                },
                {
                    15,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.86274510622025, 0.86274510622025, 0.86274510622025),
                        BorderSizePixel = 0,
                        Parent = {12},
                        Position = UDim2.new(0, 6, 0, 7),
                        Size = UDim2.new(0, 5, 0, 1)
                    }
                },
                {
                    16,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Font = 3,
                        Name = "ValueBox",
                        Parent = {7},
                        Position = UDim2.new(0, 4, 0, 0),
                        Size = UDim2.new(1, -8, 1, 0),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextTransparency = 0.10000000149012,
                        TextTruncate = 1,
                        TextXAlignment = 0
                    }
                },
                {
                    17,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "RightButton",
                        Parent = {7},
                        Position = UDim2.new(1, -20, 0, 0),
                        Size = UDim2.new(0, 20, 0, 22),
                        Text = "...",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        Visible = false
                    }
                },
                {
                    18,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "SettingsButton",
                        Parent = {7},
                        Position = UDim2.new(1, -20, 0, 0),
                        Size = UDim2.new(0, 20, 0, 22),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        Visible = false
                    }
                },
                {
                    19,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Name = "SoundPreview",
                        Parent = {7},
                        Size = UDim2.new(1, 0, 1, 0),
                        Visible = false
                    }
                },
                {
                    20,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "ControlButton",
                        Parent = {19},
                        Size = UDim2.new(0, 20, 0, 22),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14
                    }
                },
                {
                    21,
                    "ImageLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Image = Main.ResolveAsset("rbxassetid://5642383285"),
                        ImageRectOffset = Vector2.new(144, 16),
                        ImageRectSize = Vector2.new(16, 16),
                        Name = "Icon",
                        Parent = {20},
                        Position = UDim2.new(0, 2, 0, 3),
                        ScaleType = 4,
                        Size = UDim2.new(0, 16, 0, 16)
                    }
                },
                {
                    22,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.3137255012989, 0.3137255012989, 0.3137255012989),
                        BorderSizePixel = 0,
                        Name = "TimeLine",
                        Parent = {19},
                        Position = UDim2.new(0, 26, 0.5, -1),
                        Size = UDim2.new(1, -34, 0, 2)
                    }
                },
                {
                    23,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.2352941185236, 0.2352941185236, 0.2352941185236),
                        BorderColor3 = Color3.new(0.1294117718935, 0.1294117718935, 0.1294117718935),
                        Name = "Slider",
                        Parent = {22},
                        Position = UDim2.new(0, -4, 0, -8),
                        Size = UDim2.new(0, 8, 0, 18)
                    }
                },
                {
                    24,
                    "TextButton",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "EditAttributeButton",
                        Parent = {1},
                        Position = UDim2.new(1, -20, 0, 0),
                        Size = UDim2.new(0, 20, 0, 22),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14
                    }
                },
                {
                    25,
                    "ImageLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Image = Main.ResolveAsset("rbxassetid://5034718180"),
                        ImageTransparency = 0.20000000298023,
                        Name = "Icon",
                        Parent = {24},
                        Position = UDim2.new(0, 2, 0, 3),
                        Size = UDim2.new(0, 16, 0, 16)
                    }
                },
                {
                    26,
                    "TextButton",
                    {
                        AutoButtonColor = false,
                        BackgroundColor3 = Color3.new(0.2352941185236, 0.2352941185236, 0.2352941185236),
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "RowButton",
                        Parent = {1},
                        Size = UDim2.new(1, 0, 1, 0),
                        Text = "Add Attribute",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextTransparency = 0.10000000149012,
                        Visible = false
                    }
                }
            }
        )

        local fullNameFrame = Lib.Frame.new()
        local label = Lib.Label.new()
        label.Parent = fullNameFrame.Gui
        label.Position = UDim2.new(0, 2, 0, 0)
        label.Size = UDim2.new(1, -4, 1, 0)
        fullNameFrame.Visible = false
        fullNameFrame.Parent = window.Gui

        if Settings.Window.Transparency and Settings.Window.Transparency > 0 then
            Properties.EntryTemplate.BackgroundTransparency = 0.75
        end

        Properties.FullNameFrame = fullNameFrame
        Properties.FullNameFrameAttach = Lib.AttachTo(fullNameFrame)
    end

    Properties.Init = function()
        local guiItems =
            create(
            {
                {1, "Folder", {Name = "Items"}},
                {
                    2,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.20392157137394, 0.20392157137394, 0.20392157137394),
                        BorderSizePixel = 0,
                        Name = "ToolBar",
                        Parent = {1},
                        Size = UDim2.new(1, 0, 0, 22)
                    }
                },
                {
                    3,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.14901961386204, 0.14901961386204, 0.14901961386204),
                        BorderColor3 = Color3.new(0.1176470592618, 0.1176470592618, 0.1176470592618),
                        BorderSizePixel = 0,
                        Name = "SearchFrame",
                        Parent = {2},
                        Position = UDim2.new(0, 3, 0, 1),
                        Size = UDim2.new(1, -6, 0, 18)
                    }
                },
                {
                    4,
                    "TextBox",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        ClearTextOnFocus = false,
                        Font = 3,
                        Name = "SearchBox",
                        Parent = {3},
                        PlaceholderColor3 = Color3.new(0.39215689897537, 0.39215689897537, 0.39215689897537),
                        PlaceholderText = "Search properties",
                        Position = UDim2.new(0, 4, 0, 0),
                        Size = UDim2.new(1, -24, 0, 18),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        TextXAlignment = 0
                    }
                },
                {5, "UICorner", {CornerRadius = UDim.new(0, 2), Parent = {3}}},
                {
                    6,
                    "TextButton",
                    {
                        AutoButtonColor = false,
                        BackgroundColor3 = Color3.new(0.12549020349979, 0.12549020349979, 0.12549020349979),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "Reset",
                        Parent = {3},
                        Position = UDim2.new(1, -17, 0, 1),
                        Size = UDim2.new(0, 16, 0, 16),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14
                    }
                },
                {
                    7,
                    "ImageLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Image = Main.ResolveAsset("rbxassetid://5034718129"),
                        ImageColor3 = Color3.new(0.39215686917305, 0.39215686917305, 0.39215686917305),
                        Parent = {6},
                        Size = UDim2.new(0, 16, 0, 16)
                    }
                },
                {
                    8,
                    "TextButton",
                    {
                        AutoButtonColor = false,
                        BackgroundColor3 = Color3.new(0.12549020349979, 0.12549020349979, 0.12549020349979),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        Font = 3,
                        Name = "Refresh",
                        Parent = {2},
                        Position = UDim2.new(1, -20, 0, 1),
                        Size = UDim2.new(0, 18, 0, 18),
                        Text = "",
                        TextColor3 = Color3.new(1, 1, 1),
                        TextSize = 14,
                        Visible = false
                    }
                },
                {
                    9,
                    "ImageLabel",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        Image = Main.ResolveAsset("rbxassetid://5642310344"),
                        Parent = {8},
                        Position = UDim2.new(0, 3, 0, 3),
                        Size = UDim2.new(0, 12, 0, 12)
                    }
                },
                {
                    10,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(0.15686275064945, 0.15686275064945, 0.15686275064945),
                        BorderSizePixel = 0,
                        Name = "ScrollCorner",
                        Parent = {1},
                        Position = UDim2.new(1, -16, 1, -16),
                        Size = UDim2.new(0, 16, 0, 16),
                        Visible = false
                    }
                },
                {
                    11,
                    "Frame",
                    {
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,
                        Name = "List",
                        Parent = {1},
                        Position = UDim2.new(0, 0, 0, 23),
                        Size = UDim2.new(1, 0, 1, -23)
                    }
                }
            }
        )

        categoryOrder = API.CategoryOrder
        if categoryOrder and not categoryOrder.Tags then
            categoryOrder.Tags = (categoryOrder.Attributes or 9000) + 1
        end
        for category, _ in next, categoryOrder do
            if not Properties.CollapsedCategories[category] then
                expanded["CAT_" .. category] = true
            end
        end
        expanded["Sound.SoundId"] = true

        window = Lib.Window.new({ignoreGuiInset = false})
        Properties.Window = window
        window:SetTitle("Properties")

        toolBar = guiItems.ToolBar
        propsFrame = guiItems.List

        Properties.GuiElems.ToolBar = toolBar
        Properties.GuiElems.PropsFrame = propsFrame
        Properties.GuiElems.ScrollCorner = guiItems.ScrollCorner

        Properties.InitEntryStuff()

        winCons[#winCons + 1] =
            Main.Connect(window.GuiElems.Main:GetPropertyChangedSignal("AbsoluteSize"),
            function()
                if Properties.Window:IsContentVisible() then
                    Properties.UpdateView()
                    Properties.Refresh()
                end
            end
        )

        winCons[#winCons + 1] =
            Main.Connect(window.OnActivate,
            function()
                Properties.ShowExplorerProps()
            end
        )

        winCons[#winCons + 1] =
            Main.Connect(window.OnRestore,
            function()
                Properties.ShowExplorerProps()
            end
        )

        local function suspend()
            hiddenPollToken += 1
            hiddenPollRows = {}
            discArr(propCons)
        end
        addWinCon(Main.Connect(window.OnDeactivate, suspend))
        addWinCon(Main.Connect(window.OnMinimize, suspend))

        scrollV = Lib.ScrollBar.new()
        scrollV.WheelIncrement = 3
        scrollV.Gui.Position = UDim2.new(1, -16, 0, 23)
        scrollV:SetScrollFrame(propsFrame)
        addWinCon(
            Main.Connect(scrollV.Scrolled,
                function()
                    Properties.Index = scrollV.Index
                    Properties.Refresh()
                end
            )
        )

        scrollH = Lib.ScrollBar.new(true)
        scrollH.Increment = 5
        scrollH.WheelIncrement = 20
        scrollH.Gui.Position = UDim2.new(0, 0, 1, -16)
        addWinCon(
            Main.Connect(scrollH.Scrolled,
                function()
                    Properties.Refresh()
                end
            )
        )

        window.GuiElems.Line.Position = UDim2.new(0, 0, 0, 22)
        toolBar.Parent = window.GuiElems.Content
        propsFrame.Parent = window.GuiElems.Content
        guiItems.ScrollCorner.Parent = window.GuiElems.Content
        scrollV.Gui.Parent = window.GuiElems.Content
        scrollH.Gui.Parent = window.GuiElems.Content
        Properties.InitInputBox()
        Properties.ApplySettings()
        Properties.InitSearch()

        Properties.ApplyTheme = function()
            local t = Settings and Settings.Theme
            if not t then
                return
            end
            if Properties.Window and Properties.Window.ApplyTheme then
                Properties.Window:ApplyTheme()
            end
            local g = Properties.GuiElems
            if g.ToolBar then
                g.ToolBar.BackgroundColor3 = t.Main2 or g.ToolBar.BackgroundColor3
            end
            if g.PropsFrame then
                g.PropsFrame.BackgroundColor3 = t.Main1 or g.PropsFrame.BackgroundColor3
            end
            if g.ScrollCorner then
                g.ScrollCorner.BackgroundColor3 = t.Main1 or g.ScrollCorner.BackgroundColor3
            end
            Properties.Refresh()
        end
    end

    Properties.Destroy = function()
        table.clear(bulkCache)
        hiddenPollToken = hiddenPollToken + 1
        hiddenPollRows = {}
        local pt = Properties.SoundPreviewTime
        Properties.SoundPreviewTime = (pt and (pt + 1)) or tick()

        discArr(propCons)
        discArr(winCons)

        for i = 1, #propEntries do
            clrRow(i)
            local e = propEntries[i]
            if e and e.Gui then
                pcall(
                    function()
                        e.Gui:Destroy()
                    end
                )
            end
            propEntries[i] = nil
        end

        if Properties.FullNameFrameAttach then
            pcall(
                function()
                    Properties.FullNameFrameAttach.Disable()
                end
            )
        end

        if inputBox then
            pcall(
                function()
                    inputBox:Destroy()
                end
            )
        end
        inputBox = nil
        inputTextBox = nil

        if Properties.FullNameFrame then
            pcall(
                function()
                    Properties.FullNameFrame:Destroy()
                end
            )
        end
        Properties.FullNameFrame = nil
        Properties.FullNameFrameAttach = nil
        Properties.FullNameFrameIndex = nil

        if Properties.PreviewSound then
            pcall(
                function()
                    Properties.PreviewSound:Destroy()
                end
            )
            Properties.PreviewSound = nil
        end

        local ed = Properties.EnumDropdown
        Properties.EnumDropdown = nil
        closeObj(ed)

        ed = Properties.BrickColorEditor
        Properties.BrickColorEditor = nil
        closeObj(ed)

        ed = Properties.ColorEditor
        Properties.ColorEditor = nil
        closeObj(ed)

        ed = Properties.NumberSequenceEditor
        Properties.NumberSequenceEditor = nil
        closeObj(ed)

        ed = Properties.ColorSequenceEditor
        Properties.ColorSequenceEditor = nil
        closeObj(ed)

        ed = Properties.EnumContext
        Properties.EnumContext = nil
        closeObj(ed)

        ed = Properties.AttributeContext
        Properties.AttributeContext = nil
        closeObj(ed)

        local sv = scrollV
        local sh = scrollH
        scrollV = nil
        scrollH = nil

        if sv then
            pcall(
                function()
                    if sv.Destroy then
                        sv:Destroy()
                    elseif sv.Gui then
                        sv.Gui:Destroy()
                    end
                end
            )
        end

        if sh then
            pcall(
                function()
                    if sh.Destroy then
                        sh:Destroy()
                    elseif sh.Gui then
                        sh.Gui:Destroy()
                    end
                end
            )
        end

        inputProp = nil
    end

    return Properties
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
