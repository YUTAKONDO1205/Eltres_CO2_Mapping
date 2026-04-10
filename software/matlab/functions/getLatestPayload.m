function payloadData = getLatestPayload(cfg, token)
url = ['https://api.clip-viewer-lite.com/payload/latest/', cfg.deviceId];
timeoutSec = 20;
if isfield(cfg, 'requestTimeoutSec') && ~isempty(cfg.requestTimeoutSec)
    timeoutSec = cfg.requestTimeoutSec;
end

headers = weboptions(...
    'HeaderFields', {'X-API-Key', cfg.apiKey; 'Authorization', token}, ...
    'Timeout', timeoutSec);

try
    payloadData = webread(url, headers);
catch ME
    warning('clipviewer:getLatestPayloadFailed', '最新ペイロード取得失敗: %s', ME.message);
    payloadData = [];
end
end
