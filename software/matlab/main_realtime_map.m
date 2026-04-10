clear; clc;
addpath(fullfile(fileparts(mfilename('fullpath')), 'functions'));

defaultCfg = config_template();
if exist('config.m', 'file')
    cfg = applyConfigDefaults(config(), defaultCfg);
else
    error('config.m が見つかりません。config_template.m をコピーして設定してください。');
end

validateRequiredConfig(cfg, defaultCfg);

figure('Name', 'リアルタイムCO2濃度分布');
geobasemap(cfg.mapName);
title('リアルタイムCO2濃度分布');
colormap(jet);
colorbar;
clim(cfg.defaultColorRange);
hold on;

latHistory = [];
lonHistory = [];
co2History = [];

cachedLat = NaN;
cachedLon = NaN;
cachedCo2 = NaN;
cachedGpsTimestamp = NaT;
cachedCo2Timestamp = NaT;
cachedGpsFingerprint = "";
cachedCo2Fingerprint = "";
lastPayloadFingerprint = "";
lastPairFingerprint = "";

scatterPlot = geoscatter(NaN, NaN, cfg.markerSize, NaN, 'filled');

fprintf('リアルタイム監視を開始します。Ctrl+C で停止してください。\n');

while true
    token = getToken(cfg);
    if strlength(string(token)) == 0
        pause(cfg.pollIntervalSec);
        continue;
    end

    payloadData = getLatestPayload(cfg, token);
    fields = extractPayloadFields(payloadData);
    payloadTimestamp = normalizePayloadTimestamp(fields.timestamp);
    payloadFingerprint = strjoin([ ...
        valueToText(payloadTimestamp), ...
        valueToText(fields.payloadType), ...
        valueToText(fields.gps), ...
        valueToText(fields.co2)], "|");

    if payloadFingerprint == lastPayloadFingerprint
        fprintf('同一ペイロードを再取得したためスキップします\n');
        pause(cfg.pollIntervalSec);
        continue;
    end

    lastPayloadFingerprint = payloadFingerprint;

    if ~isempty(fields.gps)
        [lat, lon] = parseGpsString(fields.gps);
        if ~isnan(lat) && ~isnan(lon)
            cachedLat = lat;
            cachedLon = lon;
            cachedGpsTimestamp = fallbackTimestamp(payloadTimestamp);
            cachedGpsFingerprint = payloadFingerprint;
            fprintf('GPS更新: %.6f, %.6f\n', cachedLat, cachedLon);
        else
            fprintf('GPS解析失敗: %s\n', char(valueToText(fields.gps)));
        end
    end

    if ~isempty(fields.co2)
        co2Value = double(fields.co2);
        if isfinite(co2Value) && co2Value > 0
            cachedCo2 = co2Value;
            cachedCo2Timestamp = fallbackTimestamp(payloadTimestamp);
            cachedCo2Fingerprint = payloadFingerprint;
            fprintf('CO2更新: %.1f ppm\n', cachedCo2);
        else
            fprintf('CO2値が不正なためスキップします: %s\n', char(valueToText(fields.co2)));
        end
    end

    nowTimestamp = datetime('now', 'TimeZone', 'local');

    if ~isnat(cachedGpsTimestamp) && seconds(nowTimestamp - cachedGpsTimestamp) > cfg.maxCacheAgeSec
        fprintf('GPSキャッシュが古いため破棄します\n');
        cachedLat = NaN;
        cachedLon = NaN;
        cachedGpsTimestamp = NaT;
        cachedGpsFingerprint = "";
    end

    if ~isnat(cachedCo2Timestamp) && seconds(nowTimestamp - cachedCo2Timestamp) > cfg.maxCacheAgeSec
        fprintf('CO2キャッシュが古いため破棄します\n');
        cachedCo2 = NaN;
        cachedCo2Timestamp = NaT;
        cachedCo2Fingerprint = "";
    end

    if ~isnan(cachedLat) && ~isnan(cachedLon) && ~isnan(cachedCo2) ...
            && ~isnat(cachedGpsTimestamp) && ~isnat(cachedCo2Timestamp)
        pairGapSec = abs(seconds(cachedGpsTimestamp - cachedCo2Timestamp));
        pairFingerprint = strjoin([cachedGpsFingerprint, cachedCo2Fingerprint], "|");

        if pairGapSec > cfg.maxPairAgeSec
            fprintf('GPS/CO2 の時刻差 %.1f 秒が大きいため保留します\n', pairGapSec);
            pause(cfg.pollIntervalSec);
            continue;
        end

        if pairFingerprint == lastPairFingerprint
            fprintf('同じGPS/CO2組み合わせのため追加しません\n');
            pause(cfg.pollIntervalSec);
            continue;
        end

        latHistory(end+1,1) = cachedLat; %#ok<SAGROW>
        lonHistory(end+1,1) = cachedLon; %#ok<SAGROW>
        co2History(end+1,1) = cachedCo2; %#ok<SAGROW>

        if numel(co2History) > cfg.maxHistoryPoints
            latHistory = latHistory(end - cfg.maxHistoryPoints + 1:end);
            lonHistory = lonHistory(end - cfg.maxHistoryPoints + 1:end);
            co2History = co2History(end - cfg.maxHistoryPoints + 1:end);
        end

        set(scatterPlot, ...
            'LatitudeData', latHistory, ...
            'LongitudeData', lonHistory, ...
            'CData', co2History, ...
            'SizeData', cfg.markerSize);

        minC = min(co2History);
        maxC = max(co2History);
        if minC == maxC
            clim([minC - 1, maxC + 1]);
        else
            clim([minC, maxC]);
        end

        drawnow;
        fprintf('地図更新: 点数=%d\n', numel(co2History));
        lastPairFingerprint = pairFingerprint;

        cachedCo2 = NaN;
        cachedCo2Timestamp = NaT;
        cachedCo2Fingerprint = "";
    end

    pause(cfg.pollIntervalSec);
end

function timestamp = fallbackTimestamp(primaryTimestamp)
timestamp = primaryTimestamp;
if isnat(timestamp)
    timestamp = datetime('now', 'TimeZone', 'local');
end
end

function cfg = applyConfigDefaults(cfg, defaultCfg)
for fieldName = string(fieldnames(defaultCfg))'
    charField = char(fieldName);
    if ~isfield(cfg, charField) || isempty(cfg.(charField))
        cfg.(charField) = defaultCfg.(charField);
    end
end
end

function validateRequiredConfig(cfg, defaultCfg)
requiredFields = ["apiKey", "username", "password", "deviceId"];
for fieldName = requiredFields
    charField = char(fieldName);
    if ~isfield(cfg, charField) || isequal(cfg.(charField), defaultCfg.(charField))
        error('%s を config.m に設定してください。', charField);
    end
end
end

function textValue = valueToText(value)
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
