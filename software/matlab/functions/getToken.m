function token = getToken(cfg)
url = 'https://api.clip-viewer-lite.com/auth/token';
timeoutSec = 20;
if isfield(cfg, 'requestTimeoutSec') && ~isempty(cfg.requestTimeoutSec)
    timeoutSec = cfg.requestTimeoutSec;
end

headers = weboptions(...
    'HeaderFields', {'X-API-Key', cfg.apiKey}, ...
    'MediaType', 'application/json', ...
    'Timeout', timeoutSec);

body = jsonencode(struct('username', cfg.username, 'password', cfg.password));

try
    response = webwrite(url, body, headers);
    token = response.token;
catch ME
    warning('clipviewer:getTokenFailed', 'トークン取得失敗: %s', ME.message);
    token = '';
end
end
