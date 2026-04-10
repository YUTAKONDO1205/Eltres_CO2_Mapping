function [state, event] = updateLiveStateFromPayload(state, fields, payloadTimestamp, cfg)
event = struct(...
    'message', "", ...
    'duplicatePayload', false, ...
    'sampleAppended', false, ...
    'sample', [] ...
);

nowTimestamp = datetime('now', 'TimeZone', 'local');
payloadTimestamp = fallbackTimestamp(payloadTimestamp, nowTimestamp);
state = discardStalePending(state, nowTimestamp, cfg);

payloadFingerprint = composeFingerprint(fields, payloadTimestamp);
if payloadFingerprint == state.lastPayloadFingerprint
    event.duplicatePayload = true;
    event.message = "同一ペイロードを再取得したため状態更新をスキップしました";
    return;
end

state.lastPayloadFingerprint = payloadFingerprint;

if isstruct(fields) && ~isempty(fields.gps)
    [latitude, longitude] = parseGpsString(fields.gps);
    if ~isnan(latitude) && ~isnan(longitude)
        state.pendingGps = struct(...
            'latitude', latitude, ...
            'longitude', longitude, ...
            'timestamp', payloadTimestamp, ...
            'fingerprint', payloadFingerprint ...
        );
        event.message = sprintf('GPS 更新: %.6f, %.6f', latitude, longitude);
    end
end

if isstruct(fields) && ~isempty(fields.co2)
    co2ppm = double(fields.co2);
    if isfinite(co2ppm) && co2ppm > 0
        state.pendingCo2 = struct(...
            'co2ppm', co2ppm, ...
            'timestamp', payloadTimestamp, ...
            'fingerprint', payloadFingerprint ...
        );
        event.message = sprintf('CO2 更新: %.1f ppm', co2ppm);
    end
end

state = discardStalePending(state, nowTimestamp, cfg);
if ~isReadyForPairing(state)
    if event.message == ""
        event.message = "有効な GPS または CO2 の更新はありませんでした";
    end
    return;
end

pairGapSec = abs(seconds(state.pendingGps.timestamp - state.pendingCo2.timestamp));
if pairGapSec > cfg.maxPairAgeSec
    event.message = sprintf('GPS/CO2 の時刻差 %.1f 秒が大きいため保留しています', pairGapSec);
    return;
end

pairFingerprint = strjoin([string(state.pendingGps.fingerprint), string(state.pendingCo2.fingerprint)], "|");
if pairFingerprint == state.lastPairedFingerprint
    state.pendingCo2 = emptyPendingCo2();
    event.message = "同じ GPS/CO2 ペアのため重複追加を回避しました";
    return;
end

sample = createSampleRecord(state.pendingGps, state.pendingCo2, pairFingerprint, cfg);
if isempty(state.samples)
    state.samples = sample;
else
    state.samples(end + 1, 1) = sample;
end

if numel(state.samples) > cfg.maxHistoryPoints
    state.samples = state.samples(end - cfg.maxHistoryPoints + 1:end);
end

state.lastPairedFingerprint = pairFingerprint;
state.pendingCo2 = emptyPendingCo2();
event.sampleAppended = true;
event.sample = sample;
event.message = sprintf('サンプル追加: %.1f ppm @ %.6f, %.6f', sample.co2ppm, sample.latitude, sample.longitude);
end

function sample = createSampleRecord(pendingGps, pendingCo2, pairFingerprint, cfg)
co2ppm = pendingCo2.co2ppm;
excessOverSuburban = max(co2ppm - cfg.suburbanTargetPpm, 0);
excessOverCleanAir = max(co2ppm - cfg.cleanAirBaselinePpm, 0);

sample = struct(...
    'id', pairFingerprint, ...
    'timestamp', max([pendingGps.timestamp, pendingCo2.timestamp]), ...
    'gpsTimestamp', pendingGps.timestamp, ...
    'co2Timestamp', pendingCo2.timestamp, ...
    'latitude', pendingGps.latitude, ...
    'longitude', pendingGps.longitude, ...
    'co2ppm', co2ppm, ...
    'classification', classifyCo2Level(co2ppm, cfg), ...
    'excessOverSuburbanPpm', excessOverSuburban, ...
    'excessOverCleanAirPpm', excessOverCleanAir, ...
    'improvementPotentialPct', safePercent(excessOverSuburban, co2ppm) ...
);
end

function percentValue = safePercent(numerator, denominator)
if denominator <= 0
    percentValue = 0;
else
    percentValue = 100 * numerator / denominator;
end
end

function ready = isReadyForPairing(state)
ready = isValidPendingGps(state.pendingGps) && isValidPendingCo2(state.pendingCo2);
end

function valid = isValidPendingGps(pendingGps)
valid = isstruct(pendingGps) ...
    && isfield(pendingGps, 'latitude') ...
    && isfield(pendingGps, 'longitude') ...
    && isfield(pendingGps, 'timestamp') ...
    && ~isnan(pendingGps.latitude) ...
    && ~isnan(pendingGps.longitude) ...
    && ~isnat(pendingGps.timestamp);
end

function valid = isValidPendingCo2(pendingCo2)
valid = isstruct(pendingCo2) ...
    && isfield(pendingCo2, 'co2ppm') ...
    && isfield(pendingCo2, 'timestamp') ...
    && isfinite(pendingCo2.co2ppm) ...
    && pendingCo2.co2ppm > 0 ...
    && ~isnat(pendingCo2.timestamp);
end

function state = discardStalePending(state, nowTimestamp, cfg)
if isValidPendingGps(state.pendingGps) && seconds(nowTimestamp - state.pendingGps.timestamp) > cfg.maxCacheAgeSec
    state.pendingGps = emptyPendingGps();
end

if isValidPendingCo2(state.pendingCo2) && seconds(nowTimestamp - state.pendingCo2.timestamp) > cfg.maxCacheAgeSec
    state.pendingCo2 = emptyPendingCo2();
end
end

function fingerprint = composeFingerprint(fields, payloadTimestamp)
fingerprint = strjoin([ ...
    stringifyValue(payloadTimestamp), ...
    stringifyValue(readField(fields, 'payloadType')), ...
    stringifyValue(readField(fields, 'gps')), ...
    stringifyValue(readField(fields, 'co2'))], "|");
end

function value = readField(sourceStruct, fieldName)
value = [];
if isstruct(sourceStruct) && isfield(sourceStruct, fieldName)
    value = sourceStruct.(fieldName);
end
end

function textValue = stringifyValue(value)
if isempty(value)
    textValue = "";
    return;
end

if isdatetime(value)
    if isnat(value)
        textValue = "";
    else
        textValue = string(value);
    end
    return;
end

if isstring(value)
    if isempty(value)
        textValue = "";
    else
        textValue = value(1);
    end
    return;
end

if ischar(value)
    textValue = string(value);
    return;
end

if isnumeric(value) || islogical(value)
    if isscalar(value)
        textValue = string(value);
    else
        textValue = string(value(1));
    end
    return;
end

textValue = string(class(value));
end

function timestamp = fallbackTimestamp(candidateTimestamp, defaultTimestamp)
timestamp = candidateTimestamp;
if ~isdatetime(timestamp) || isnat(timestamp)
    timestamp = defaultTimestamp;
end
end

function pendingCo2 = emptyPendingCo2()
pendingCo2 = struct(...
    'co2ppm', NaN, ...
    'timestamp', NaT, ...
    'fingerprint', "" ...
);
end

function pendingGps = emptyPendingGps()
pendingGps = struct(...
    'latitude', NaN, ...
    'longitude', NaN, ...
    'timestamp', NaT, ...
    'fingerprint', "" ...
);
end
