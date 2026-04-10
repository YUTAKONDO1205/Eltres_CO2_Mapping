function cfg = config_template()
% 自分用にコピーして config.m を作成してください。
% 例: copyfile('config_template.m', 'config.m')

cfg.apiKey = 'YOUR_API_KEY';
cfg.username = 'YOUR_USERNAME';
cfg.password = 'YOUR_PASSWORD';
cfg.deviceId = 'YOUR_DEVICE_ID';

cfg.pollIntervalSec = 60;
cfg.requestTimeoutSec = 20;
cfg.maxPairAgeSec = 180;
cfg.maxCacheAgeSec = 300;
cfg.maxHistoryPoints = 500;
cfg.markerSize = 60;
cfg.defaultColorRange = [400, 1000];
cfg.mapName = 'grayland';
end
