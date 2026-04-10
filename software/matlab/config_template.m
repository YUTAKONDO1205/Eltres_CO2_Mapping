function cfg = config_template()
% 自分用にコピーして config.m を作成してください。
% 例: copyfile('config_template.m', 'config.m')

matlabDir = fileparts(mfilename('fullpath'));
softwareDir = fileparts(matlabDir);

cfg.projectName = 'SPRESENSE + ELTRES CO2 Mapping';
cfg.apiKey = 'YOUR_API_KEY';
cfg.username = 'YOUR_USERNAME';
cfg.password = 'YOUR_PASSWORD';
cfg.deviceId = 'YOUR_DEVICE_ID';

cfg.pollIntervalSec = 60;
cfg.requestTimeoutSec = 20;
cfg.maxPairAgeSec = 180;
cfg.maxCacheAgeSec = 300;
cfg.maxHistoryPoints = 500;
cfg.rollingWindowSize = 12;

cfg.suburbanTargetPpm = 500;
cfg.cleanAirBaselinePpm = 420;
cfg.elevatedThresholdPpm = 650;
cfg.hotspotThresholdPpm = 800;

cfg.markerSize = 60;
cfg.defaultColorRange = [400, 1000];
cfg.mapName = 'grayland';
cfg.defaultMapCenter = [35.6762, 139.6503];
cfg.defaultMapZoom = 11;

cfg.outputDir = fullfile(softwareDir, 'output');
cfg.stateFilePath = fullfile(cfg.outputDir, 'live_state.mat');
cfg.exportCsvPath = fullfile(cfg.outputDir, 'sample_history.csv');
cfg.dashboardJsonPath = fullfile(softwareDir, 'web', 'data', 'live_dashboard.json');
end
