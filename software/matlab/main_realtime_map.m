clear; clc;

scriptDir = fileparts(mfilename('fullpath'));
addpath(fullfile(scriptDir, 'functions'));

defaultCfg = config_template();
if exist('config.m', 'file')
    cfg = applyConfigDefaults(config(), defaultCfg);
else
    error('config.m が見つかりません。config_template.m をコピーして設定してください。');
end

validateRequiredConfig(cfg, defaultCfg);

state = loadLiveState(cfg);
[figureHandle, scatterPlot] = initializeMapFigure(cfg);

snapshot = buildDashboardSnapshot(state, cfg);
refreshMapPlot(scatterPlot, snapshot, cfg);
writeDashboardArtifacts(snapshot, cfg);

fprintf('リアルタイム監視を開始します。Ctrl+C で停止してください。\n');
fprintf('Web ダッシュボード用 JSON: %s\n', char(string(cfg.dashboardJsonPath)));

while ishandle(figureHandle)
    loopStart = datetime('now', 'TimeZone', 'local');

    try
        token = getToken(cfg);
        if strlength(string(token)) == 0
            fprintf('[%s] トークン取得失敗のため次の周期まで待機します\n', char(string(loopStart, 'HH:mm:ss')));
        else
            payloadData = getLatestPayload(cfg, token);
            fields = extractPayloadFields(payloadData);
            payloadTimestamp = normalizePayloadTimestamp(fields.timestamp);

            [state, event] = updateLiveStateFromPayload(state, fields, payloadTimestamp, cfg);
            if strlength(event.message) > 0
                fprintf('[%s] %s\n', char(string(loopStart, 'HH:mm:ss')), char(event.message));
            end
        end

        snapshot = buildDashboardSnapshot(state, cfg);
        refreshMapPlot(scatterPlot, snapshot, cfg);
        writeDashboardArtifacts(snapshot, cfg);
        saveLiveState(state, cfg);
    catch ME
        warning('pipeline:loopFailed', '監視ループでエラーが発生しました: %s', ME.message);
    end

    pause(cfg.pollIntervalSec);
end

function [figureHandle, scatterPlot] = initializeMapFigure(cfg)
figureHandle = figure('Name', 'リアルタイムCO2濃度分布');
geobasemap(cfg.mapName);
title('リアルタイムCO2濃度分布');
colormap(jet);
colorbar;
clim(cfg.defaultColorRange);
hold on;

scatterPlot = geoscatter(NaN, NaN, cfg.markerSize, NaN, 'filled');
end

function refreshMapPlot(scatterPlot, snapshot, cfg)
samples = snapshot.map.samples;

if isempty(samples)
    set(scatterPlot, ...
        'LatitudeData', NaN, ...
        'LongitudeData', NaN, ...
        'CData', NaN, ...
        'SizeData', cfg.markerSize);
    geolimits(autoLatitudeLimits(cfg.defaultMapCenter(1)), autoLongitudeLimits(cfg.defaultMapCenter(2)));
    clim(cfg.defaultColorRange);
    drawnow;
    return;
end

latitudes = [samples.latitude]';
longitudes = [samples.longitude]';
co2Values = [samples.co2ppm]';

set(scatterPlot, ...
    'LatitudeData', latitudes, ...
    'LongitudeData', longitudes, ...
    'CData', co2Values, ...
    'SizeData', cfg.markerSize);

if isscalar(co2Values) || min(co2Values) == max(co2Values)
    clim([co2Values(1) - 1, co2Values(1) + 1]);
else
    clim([min(co2Values), max(co2Values)]);
end

geolimits(paddedLimits(latitudes, 0.02), paddedLimits(longitudes, 0.02));
drawnow;
end

function limits = autoLatitudeLimits(centerLatitude)
limits = [centerLatitude - 0.1, centerLatitude + 0.1];
end

function limits = autoLongitudeLimits(centerLongitude)
limits = [centerLongitude - 0.1, centerLongitude + 0.1];
end

function limits = paddedLimits(values, padding)
minimumValue = min(values);
maximumValue = max(values);
limits = [minimumValue - padding, maximumValue + padding];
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
