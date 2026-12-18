local _, L = ...
local fmt = string.format

local DEFAULT_SPIKE_MS = 33.3
local MIN_SPIKE_MS = 1
local MAX_SPIKE_MS = 5000
local MAX_STAGES = 40
local MAX_SPIKES = 40
local TARGET_ADDON = "RallyCall"
local LAB_ADDON = "RallyCallLab"

local perfFrame = CreateFrame("Frame", nil, UIParent)
perfFrame:Hide()

local active = nil

local function available(v)
    return not (issecretvalue and issecretvalue(v)) and v ~= nil
end

local function finiteNumber(v)
    return available(v) and type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function sanitizeLabel(text, fallback)
    if type(text) ~= "string" then return fallback end
    local clean = text:gsub("[%z\1-\31\127]+", " "):gsub("|", "｜"):gsub("^%s+", ""):gsub("%s+$", "")
    if clean == "" then return fallback end
    if #clean > 48 then
        local cut = 48
        local nextByte = clean:byte(cut + 1)
        if nextByte and nextByte >= 128 and nextByte < 192 then
            while cut > 0 do
                local b = clean:byte(cut)
                cut = cut - 1
                if b < 128 or b >= 192 then break end
            end
        end
        clean = clean:sub(1, cut)
    end
    return clean ~= "" and clean or fallback
end

local function parseSpikeThreshold(value)
    local n = tonumber(value)
    if not finiteNumber(n) then return DEFAULT_SPIKE_MS end
    if n < MIN_SPIKE_MS then return MIN_SPIKE_MS end
    if n > MAX_SPIKE_MS then return MAX_SPIKE_MS end
    return n
end

local function now()
    if type(GetTime) == "function" then
        local ok, t = pcall(GetTime)
        if ok and finiteNumber(t) then return t end
    end
    if os and type(os.clock) == "function" then
        local ok, t = pcall(os.clock)
        if ok and finiteNumber(t) then return t end
    end
    return 0
end

local function isAddonLoaded(name)
    local fn = (C_AddOns and type(C_AddOns.IsAddOnLoaded) == "function" and C_AddOns.IsAddOnLoaded)
        or (type(IsAddOnLoaded) == "function" and IsAddOnLoaded)
    if not fn then return nil, false end
    local ok, first, second = pcall(fn, name)
    if not ok then return nil, false end
    if available(second) and type(second) == "boolean" then return second, true end
    if available(first) and type(first) == "boolean" then return first, true end
    return nil, false
end

local function isPanelVisible()
    local root = RallyCallPanel
    if not root or type(root.IsVisible) ~= "function" then return false end
    local ok, visible = pcall(root.IsVisible, root)
    return ok and available(visible) and visible == true
end

local function readFps()
    if type(GetFramerate) ~= "function" then return nil end
    local ok, fps = pcall(GetFramerate)
    if ok and finiteNumber(fps) then return fps end
    return nil
end

local function readScriptProfileFlag()
    if type(GetCVarBool) == "function" then
        local ok, flag = pcall(GetCVarBool, "scriptProfile")
        if ok and available(flag) and type(flag) == "boolean" then return flag end
    end
    if type(GetCVar) == "function" then
        local ok, raw = pcall(GetCVar, "scriptProfile")
        if ok and available(raw) then
            local s = tostring(raw)
            if s == "1" or s == "true" then return true end
            if s == "0" or s == "false" then return false end
        end
    end
    return nil
end

local function readMemory(rcLoaded)
    if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then
        return { available = false, status = "不可用", didQuery = false }
    end
    local okUpdate = pcall(UpdateAddOnMemoryUsage)
    if not okUpdate then
        return { available = false, status = "调用失败", didQuery = true }
    end
    local rcKB
    if rcLoaded ~= false then
        local ok, val = pcall(GetAddOnMemoryUsage, TARGET_ADDON)
        if ok and finiteNumber(val) then rcKB = val end
    end
    local labKB
    local okLab, valLab = pcall(GetAddOnMemoryUsage, LAB_ADDON)
    if okLab and finiteNumber(valLab) then labKB = valLab end
    return {
        available = true,
        status = "可用",
        rcKB = rcKB,
        labKB = labKB,
        didQuery = true,
    }
end

local function readProfilerCpu(rcLoaded)
    if type(C_AddOnProfiler) ~= "table"
        or type(C_AddOnProfiler.IsEnabled) ~= "function"
        or type(C_AddOnProfiler.GetAddOnMetric) ~= "function" then
        return { available = false, status = "不可用" }
    end
    local okEnabled, enabled = pcall(C_AddOnProfiler.IsEnabled)
    if not okEnabled or not available(enabled) then
        return { available = false, status = "读取失败" }
    end
    if not enabled then
        return { available = false, status = "未启用" }
    end
    local metricsEnum = Enum and Enum.AddOnProfilerMetric
    if type(metricsEnum) ~= "table" then
        return { available = false, status = "指标枚举缺失" }
    end
    local res = { available = true, status = "可用" }
    if rcLoaded == false then
        return res
    end
    local function getMetric(key)
        local metricId = metricsEnum[key]
        if metricId == nil then return nil end
        local ok, val = pcall(C_AddOnProfiler.GetAddOnMetric, TARGET_ADDON, metricId)
        if ok and finiteNumber(val) then return val end
        return nil
    end
    res.sessionAvg = getMetric("SessionAverageTime")
    res.recentAvg = getMetric("RecentAverageTime")
    res.peak = getMetric("PeakTime")
    res.last = getMetric("LastTime")
    res.over5 = getMetric("CountTimeOver5Ms")
    res.over10 = getMetric("CountTimeOver10Ms")
    res.over50 = getMetric("CountTimeOver50Ms")
    return res
end

local function readLegacyCpu(rcLoaded)
    local flag = readScriptProfileFlag()
    if flag == nil then
        return { available = false, flag = nil, status = "不可用", didQuery = false }
    end
    if flag == false then
        return { available = false, flag = false, status = "off(未修改)", didQuery = false }
    end
    if type(UpdateAddOnCPUUsage) ~= "function" or type(GetAddOnCPUUsage) ~= "function" then
        return { available = false, flag = true, status = "API不可用", didQuery = false }
    end
    local okUpdate = pcall(UpdateAddOnCPUUsage)
    if not okUpdate then
        return { available = false, flag = true, status = "调用失败", didQuery = true }
    end
    local rcMs
    if rcLoaded ~= false then
        local ok, val = pcall(GetAddOnCPUUsage, TARGET_ADDON)
        if ok and finiteNumber(val) then rcMs = val end
    end
    local labMs
    local okLab, valLab = pcall(GetAddOnCPUUsage, LAB_ADDON)
    if okLab and finiteNumber(valLab) then labMs = valLab end
    return {
        available = true,
        flag = true,
        status = "可用(scriptProfile=on)",
        rcMs = rcMs,
        labMs = labMs,
        didQuery = true,
    }
end

local function captureSample()
    local rcLoaded, rcKnown = isAddonLoaded(TARGET_ADDON)
    local mem = readMemory(rcLoaded)
    local profiler = readProfilerCpu(rcLoaded)
    local legacy = readLegacyCpu(rcLoaded)
    return {
        at = now(),
        rcLoaded = rcLoaded,
        rcKnown = rcKnown,
        panelVisible = isPanelVisible(),
        fps = readFps(),
        mem = mem,
        profiler = profiler,
        legacy = legacy,
        didQuery = (mem.didQuery or legacy.didQuery) == true,
    }
end

local function newFrameStats()
    return {
        frames = 0,
        totalMs = 0,
        minMs = nil,
        maxMs = 0,
        spikes = 0,
        over33 = 0,
        over50 = 0,
        over100 = 0,
    }
end

local function onUpdate(_, elapsed)
    local s = active
    if not s then return end
    if s.skipNextFrame then
        s.skipNextFrame = false
        s.skippedFrames = s.skippedFrames + 1
        return
    end
    if type(elapsed) ~= "number" or elapsed < 0 or elapsed ~= elapsed or elapsed == math.huge then
        return
    end
    local ms = elapsed * 1000
    local total = s.total
    local stage = s.stage

    total.frames = total.frames + 1
    total.totalMs = total.totalMs + ms
    if not total.minMs or ms < total.minMs then total.minMs = ms end
    if ms > total.maxMs then
        total.maxMs = ms
        s.peakMs = ms
        s.peakAt = now() - s.startedAt
        s.peakStage = s.currentStage
        s.peakVisible = isPanelVisible()
    end

    stage.frames = stage.frames + 1
    stage.totalMs = stage.totalMs + ms
    if not stage.minMs or ms < stage.minMs then stage.minMs = ms end
    if ms > stage.maxMs then stage.maxMs = ms end

    if ms >= 33.3 then
        total.over33 = total.over33 + 1
        stage.over33 = stage.over33 + 1
    end
    if ms >= 50 then
        total.over50 = total.over50 + 1
        stage.over50 = stage.over50 + 1
    end
    if ms >= 100 then
        total.over100 = total.over100 + 1
        stage.over100 = stage.over100 + 1
    end

    if ms >= s.spikeMs then
        total.spikes = total.spikes + 1
        stage.spikes = stage.spikes + 1
        if #s.spikes < MAX_SPIKES then
            s.spikes[#s.spikes + 1] = {
                t = now() - s.startedAt,
                ms = ms,
                stage = s.currentStage,
                visible = isPanelVisible(),
            }
        else
            s.droppedSpikes = s.droppedSpikes + 1
        end
    end
end

local function fmtKB(v)
    return finiteNumber(v) and fmt("%.1fKB", v) or "na"
end

local function fmtSignedKB(v)
    if not finiteNumber(v) then return "na" end
    return fmt("%+.1fKB", v)
end

local function fmtMs(v)
    return finiteNumber(v) and fmt("%.2fms", v) or "na"
end

local function fmtSignedMs(v)
    if not finiteNumber(v) then return "na" end
    return fmt("%+.2fms", v)
end

local function loadedLabel(sample)
    if sample.rcLoaded == true then return "已加载" end
    if sample.rcLoaded == false then return "未加载" end
    return "未知"
end

local function envLines()
    if type(L.environment) == "function" then
        local ok, lines = pcall(L.environment)
        if ok and type(lines) == "table" and #lines > 0 then return lines end
    end
    return { "RallyCallLab 0.3.0" }
end

local function formatCpuInline(sample, prevSample, dt)
    local parts = {}
    local p = sample.profiler
    if p and p.available then
        if sample.rcLoaded == false then
            parts[#parts + 1] = "prof=未加载"
        else
            local seg = fmt("prof(rec=%s peak=%s", fmtMs(p.recentAvg), fmtMs(p.peak))
            if finiteNumber(p.over5) then
                if prevSample and prevSample.profiler and finiteNumber(prevSample.profiler.over5) then
                    seg = seg .. fmt(" d>5ms=%+d", math.floor(p.over5 - prevSample.profiler.over5 + 0.5))
                else
                    seg = seg .. fmt(" >5ms=%d", math.floor(p.over5 + 0.5))
                end
            end
            parts[#parts + 1] = seg .. ")"
        end
    end
    local leg = sample.legacy
    if leg and leg.available then
        if sample.rcLoaded == false then
            parts[#parts + 1] = "cpu=未加载"
        elseif finiteNumber(leg.rcMs) then
            local delta = prevSample and prevSample.legacy and finiteNumber(prevSample.legacy.rcMs)
                and (leg.rcMs - prevSample.legacy.rcMs) or nil
            if delta ~= nil then
                local rate = (finiteNumber(dt) and dt > 0) and fmt(" %.2fms/s", delta / dt) or ""
                parts[#parts + 1] = fmt("cpu=%s(%s%s)", fmtMs(leg.rcMs), fmtSignedMs(delta), rate)
            else
                parts[#parts + 1] = fmt("cpu=%s", fmtMs(leg.rcMs))
            end
        end
    end
    if #parts == 0 then
        return "cpu=不可用"
    end
    return table.concat(parts, " ")
end

local function formatStageLine(index, entry)
    local sample = entry.sample
    local memText
    if not sample.mem.available then
        memText = "rcMem=不可用"
    elseif sample.rcLoaded == false then
        memText = fmt("rcMem=未加载 labMem=%s", fmtKB(sample.mem.labKB))
    else
        local deltaText = entry.rcMemDeltaPrev ~= nil and fmt("(%s)", fmtSignedKB(entry.rcMemDeltaPrev)) or ""
        memText = fmt("rcMem=%s%s labMem=%s", fmtKB(sample.mem.rcKB), deltaText, fmtKB(sample.mem.labKB))
    end
    local fpsText = finiteNumber(sample.fps) and fmt("%.1f", sample.fps) or "na"
    local cpuText = formatCpuInline(sample, entry.prevSample, entry.dt)
    if index == 0 then
        return fmt("阶段 #0 t=0.0s label=%s visible=%s fps=%s %s %s",
            entry.label, tostring(sample.panelVisible), fpsText, memText, cpuText)
    end
    local fs = entry.frames
    local avg = fs.frames > 0 and (fs.totalMs / fs.frames) or nil
    return fmt("阶段 #%d t=%.1fs dt=%.1fs label=%s visible=%s fps=%s frames=%d avg=%s max=%s spikes=%d %s %s",
        index, entry.t, entry.dt, entry.label, tostring(sample.panelVisible), fpsText,
        fs.frames, fmtMs(avg), fs.frames > 0 and fmtMs(fs.maxMs) or "na", fs.spikes, memText, cpuText)
end

local function formatCpuSummary(first, last, duration)
    local parts = {}
    local p = last.profiler
    if p and p.available then
        if last.rcLoaded == false then
            parts[#parts + 1] = "profiler=目标未加载"
        else
            local over5 = finiteNumber(p.over5) and tostring(math.floor(p.over5 + 0.5)) or "na"
            local over10 = finiteNumber(p.over10) and tostring(math.floor(p.over10 + 0.5)) or "na"
            local over50 = finiteNumber(p.over50) and tostring(math.floor(p.over50 + 0.5)) or "na"
            parts[#parts + 1] = fmt("profiler(最近=%s 会话=%s 峰值=%s 末帧=%s >5ms=%s >10ms=%s >50ms=%s)",
                fmtMs(p.recentAvg), fmtMs(p.sessionAvg), fmtMs(p.peak), fmtMs(p.last), over5, over10, over50)
        end
    else
        parts[#parts + 1] = "profiler=" .. ((p and p.status) or "不可用")
    end

    local leg = last.legacy
    if leg and leg.available then
        if last.rcLoaded == false then
            parts[#parts + 1] = "legacy=目标未加载"
        elseif finiteNumber(leg.rcMs) then
            local startMs = first and first.legacy and finiteNumber(first.legacy.rcMs) and first.legacy.rcMs or nil
            if startMs ~= nil then
                local delta = leg.rcMs - startMs
                local rate = (finiteNumber(duration) and duration > 0) and fmt(" 均速=%.2fms/s", delta / duration) or ""
                parts[#parts + 1] = fmt("legacy(RallyCall 起始=%s 结束=%s 变化=%s%s Lab=%s)",
                    fmtMs(startMs), fmtMs(leg.rcMs), fmtSignedMs(delta), rate, fmtMs(leg.labMs))
            else
                parts[#parts + 1] = fmt("legacy(RallyCall=%s Lab=%s)", fmtMs(leg.rcMs), fmtMs(leg.labMs))
            end
        else
            parts[#parts + 1] = "legacy=读取失败"
        end
    else
        parts[#parts + 1] = "legacy=" .. ((leg and leg.status) or "不可用")
    end
    return "CPU摘要  " .. table.concat(parts, "   ")
end

local function formatSessionReport(s)
    local duration = math.max(0, s.endedAt - s.startedAt)
    local total = s.total
    local avgMs = total.frames > 0 and (total.totalMs / total.frames) or nil
    local first = s.startSample
    local last = s.lastSample

    local lines = {}
    lines[#lines + 1] = fmt("性能观测完成   时长 %.1fs   帧数 %d   均帧 %s   峰值 %s   尖峰(>=%.1fms) %d",
        duration, total.frames, fmtMs(avgMs), total.frames > 0 and fmtMs(total.maxMs) or "na",
        s.spikeMs, total.spikes)
    lines[#lines + 1] = "模式 性能观测"
    for _, line in ipairs(envLines()) do
        lines[#lines + 1] = line
    end
    lines[#lines + 1] = fmt("目标插件 RallyCall=%s   当前窗口可见=%s   观测自耗跳过帧=%d   未触发GC   未修改CVar",
        loadedLabel(last), tostring(last.panelVisible), s.skippedFrames)
    lines[#lines + 1] = fmt("能力状态 memory=%s   profiler=%s   scriptProfile=%s",
        last.mem.status, last.profiler.status, last.legacy.status)

    if last.mem.available then
        if last.rcLoaded == false and first.rcLoaded == false then
            local labDelta = (finiteNumber(first.mem.labKB) and finiteNumber(last.mem.labKB))
                and (last.mem.labKB - first.mem.labKB) or nil
            lines[#lines + 1] = fmt("内存摘要 RallyCall=未加载   Lab=%s(%s)",
                fmtKB(last.mem.labKB), fmtSignedKB(labDelta))
        else
            local rcDelta = (finiteNumber(first.mem.rcKB) and finiteNumber(last.mem.rcKB))
                and (last.mem.rcKB - first.mem.rcKB) or nil
            local labDelta = (finiteNumber(first.mem.labKB) and finiteNumber(last.mem.labKB))
                and (last.mem.labKB - first.mem.labKB) or nil
            lines[#lines + 1] = fmt("内存摘要 RallyCall 起始=%s   结束=%s   变化=%s   阶段峰值=%s   Lab=%s(%s)",
                fmtKB(first.mem.rcKB), fmtKB(last.mem.rcKB), fmtSignedKB(rcDelta),
                fmtKB(s.peakMemKB), fmtKB(last.mem.labKB), fmtSignedKB(labDelta))
        end
    else
        lines[#lines + 1] = "内存摘要 不可用(" .. last.mem.status .. ")"
    end

    lines[#lines + 1] = formatCpuSummary(first, last, duration)

    local peakInfo = ""
    if s.peakMs and s.peakAt then
        peakInfo = fmt(" peakAt=%.1fs(%s, visible=%s)", s.peakAt, s.peakStage or "", tostring(s.peakVisible))
    end
    lines[#lines + 1] = fmt("帧时间摘要 frames=%d avg=%s min=%s max=%s spikes(>=%.1fms)=%d >=33.3ms=%d >=50ms=%d >=100ms=%d%s",
        total.frames, fmtMs(avgMs), fmtMs(total.minMs), total.frames > 0 and fmtMs(total.maxMs) or "na",
        s.spikeMs, total.spikes, total.over33, total.over50, total.over100, peakInfo)

    local stageHeader = fmt("阶段快照 共 %d 条", #s.stages)
    if s.droppedStages > 0 then
        stageHeader = stageHeader .. fmt(" (超出上限省略 %d 条)", s.droppedStages)
    end
    lines[#lines + 1] = stageHeader
    for i, entry in ipairs(s.stages) do
        lines[#lines + 1] = formatStageLine(i - 1, entry)
    end

    local spikeHeader = fmt("尖峰明细 共 %d 条 (阈值 >=%.1fms)", total.spikes, s.spikeMs)
    if s.droppedSpikes > 0 then
        spikeHeader = spikeHeader .. fmt(" (仅保留前 %d 条，省略 %d 条)", #s.spikes, s.droppedSpikes)
    end
    lines[#lines + 1] = spikeHeader
    if #s.spikes == 0 then
        lines[#lines + 1] = "尖峰 无"
    else
        for i, sp in ipairs(s.spikes) do
            lines[#lines + 1] = fmt("尖峰 #%d t=%.1fs ms=%.2f stage=%s visible=%s",
                i, sp.t, sp.ms, sp.stage, tostring(sp.visible))
        end
    end
    return lines
end

local function formatSingleSnapshot(label, sample)
    local lines = {}
    local memBrief = not sample.mem.available and "内存不可用"
        or (sample.rcLoaded == false and "RallyCall未加载" or ("RallyCall " .. fmtKB(sample.mem.rcKB)))
    local fpsBrief = finiteNumber(sample.fps) and fmt("FPS %.1f", sample.fps) or "FPS na"
    lines[#lines + 1] = fmt("性能快照[%s]   %s   %s   窗口可见=%s",
        label, memBrief, fpsBrief, tostring(sample.panelVisible))
    lines[#lines + 1] = "模式 性能快照"
    for _, line in ipairs(envLines()) do
        lines[#lines + 1] = line
    end
    lines[#lines + 1] = fmt("目标插件 RallyCall=%s   当前窗口可见=%s   单次快照(无OnUpdate)   未触发GC   未修改CVar",
        loadedLabel(sample), tostring(sample.panelVisible))
    lines[#lines + 1] = fmt("能力状态 memory=%s   profiler=%s   scriptProfile=%s",
        sample.mem.status, sample.profiler.status, sample.legacy.status)
    if sample.mem.available then
        if sample.rcLoaded == false then
            lines[#lines + 1] = fmt("内存摘要 RallyCall=未加载   Lab=%s", fmtKB(sample.mem.labKB))
        else
            lines[#lines + 1] = fmt("内存摘要 RallyCall=%s   Lab=%s", fmtKB(sample.mem.rcKB), fmtKB(sample.mem.labKB))
        end
    else
        lines[#lines + 1] = "内存摘要 不可用(" .. sample.mem.status .. ")"
    end
    lines[#lines + 1] = formatCpuSummary(nil, sample, nil)
    lines[#lines + 1] = formatStageLine(0, { label = label, sample = sample })
    return lines
end

local function trackPeakMem(s, sample)
    if sample.mem.available and finiteNumber(sample.mem.rcKB) then
        if not s.peakMemKB or sample.mem.rcKB > s.peakMemKB then
            s.peakMemKB = sample.mem.rcKB
        end
    end
end

local P = {}
P.frame = perfFrame
P.DEFAULT_SPIKE_MS = DEFAULT_SPIKE_MS

function P.isRunning()
    return active ~= nil
end

function P.capabilities()
    local rcLoaded = isAddonLoaded(TARGET_ADDON)
    local hasMem = type(UpdateAddOnMemoryUsage) == "function" and type(GetAddOnMemoryUsage) == "function"
    local hasProfiler = type(C_AddOnProfiler) == "table"
        and type(C_AddOnProfiler.IsEnabled) == "function"
        and type(C_AddOnProfiler.GetAddOnMetric) == "function"
    local profilerEnabled = false
    if hasProfiler then
        local ok, enabled = pcall(C_AddOnProfiler.IsEnabled)
        profilerEnabled = ok and available(enabled) and enabled == true
    end
    local scriptProfile = readScriptProfileFlag()
    local hasLegacyApi = type(UpdateAddOnCPUUsage) == "function" and type(GetAddOnCPUUsage) == "function"
    return {
        rcLoaded = rcLoaded,
        panelVisible = isPanelVisible(),
        memory = hasMem,
        profiler = hasProfiler and profilerEnabled,
        profilerPresent = hasProfiler,
        scriptProfile = scriptProfile,
        legacyCpu = scriptProfile == true and hasLegacyApi,
    }
end

function P.status()
    if not active then
        return {
            running = false,
            elapsed = 0,
            frames = 0,
            spikes = 0,
            maxMs = 0,
            spikeMs = DEFAULT_SPIKE_MS,
            stages = 0,
            currentStage = nil,
            capabilities = P.capabilities(),
        }
    end
    return {
        running = true,
        elapsed = math.max(0, now() - active.startedAt),
        frames = active.total.frames,
        spikes = active.total.spikes,
        maxMs = active.total.maxMs,
        spikeMs = active.spikeMs,
        stages = #active.stages,
        currentStage = active.currentStage,
        capabilities = P.capabilities(),
    }
end

function P.start(spikeMs, label)
    if active then
        return false, "性能观测已在运行，请先停止"
    end
    local threshold = parseSpikeThreshold(spikeMs)
    local stageLabel = sanitizeLabel(label, "开始")
    local sample = captureSample()
    local startedAt = sample.at
    active = {
        startedAt = startedAt,
        lastStageAt = startedAt,
        spikeMs = threshold,
        currentStage = stageLabel,
        startSample = sample,
        lastSample = sample,
        peakMemKB = nil,
        total = newFrameStats(),
        stage = newFrameStats(),
        stages = {
            {
                t = 0,
                dt = 0,
                label = stageLabel,
                sample = sample,
                prevSample = nil,
                rcMemDeltaPrev = nil,
                frames = newFrameStats(),
            },
        },
        stageSeq = 0,
        droppedStages = 0,
        spikes = {},
        droppedSpikes = 0,
        skipNextFrame = sample.didQuery,
        skippedFrames = 0,
    }
    trackPeakMem(active, sample)
    perfFrame:Show()
    perfFrame:SetScript("OnUpdate", onUpdate)
    return true, fmt("已开始性能观测   阈值>=%.1fms   基线=%s   RallyCall=%s",
        threshold, stageLabel, loadedLabel(sample))
end

local function appendStage(s, label, sample)
    local t = math.max(0, sample.at - s.startedAt)
    local dt = math.max(0, sample.at - s.lastStageAt)
    local prev = s.lastSample
    local memDelta = (sample.mem.available and prev.mem.available
        and finiteNumber(sample.mem.rcKB) and finiteNumber(prev.mem.rcKB))
        and (sample.mem.rcKB - prev.mem.rcKB) or nil
    local entry = {
        t = t,
        dt = dt,
        label = label,
        sample = sample,
        prevSample = prev,
        rcMemDeltaPrev = memDelta,
        frames = s.stage,
    }
    trackPeakMem(s, sample)
    s.stageSeq = s.stageSeq + 1
    if #s.stages < MAX_STAGES then
        s.stages[#s.stages + 1] = entry
    else
        s.droppedStages = s.droppedStages + 1
    end
    s.stage = newFrameStats()
    s.lastStageAt = sample.at
    s.lastSample = sample
    s.currentStage = label
    if sample.didQuery then
        s.skipNextFrame = true
    end
    return entry, s.stageSeq
end

function P.mark(label)
    if not active then
        return false, "尚未开始性能观测，请先运行 /rclab perf start"
    end
    local stageLabel = sanitizeLabel(label, fmt("阶段%d", active.stageSeq + 1))
    local sample = captureSample()
    local entry, seq = appendStage(active, stageLabel, sample)
    return true, formatStageLine(seq, entry)
end

function P.stop(label)
    if not active then
        return false, "尚未开始性能观测"
    end
    perfFrame:SetScript("OnUpdate", nil)
    perfFrame:Hide()
    local s = active
    active = nil
    local stageLabel = sanitizeLabel(label, "结束")
    local sample = captureSample()
    appendStage(s, stageLabel, sample)
    s.endedAt = sample.at
    return true, formatSessionReport(s)
end

function P.snap(label)
    local stageLabel = sanitizeLabel(label, "即时")
    local sample = captureSample()
    if active and sample.didQuery then
        active.skipNextFrame = true
    end
    return formatSingleSnapshot(stageLabel, sample)
end

L.perf = P
