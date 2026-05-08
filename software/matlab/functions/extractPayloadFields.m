function fields = extractPayloadFields(payloadData)
% API レスポンス差異を吸収するための簡易抽出関数

fields = struct(...
    'gps', [], ...
    'co2', [], ...
    'timestamp', [], ...
    'payloadType', [] ...
);

if isempty(payloadData)
    return;
end

if ~isstruct(payloadData)
    return;
end

if isfield(payloadData, 'payload')
    payload = payloadData.payload;
else
    payload = payloadData;
end

if ~isstruct(payload)
    return;
end

fields.gps = extractGpsField(payload);

if isfield(payload, 'carbonDioxide')
    fields.co2 = extractScalarValue(payload.carbonDioxide);
elseif isfield(payload, 'co2')
    fields.co2 = extractScalarValue(payload.co2);
end

fields.timestamp = extractFirstField(payloadData, ["timestamp", "sentAt", "receivedAt", "createdAt", "recordedAt"]);
if isempty(fields.timestamp)
    fields.timestamp = extractFirstField(payload, ["timestamp", "sentAt", "receivedAt", "createdAt", "recordedAt"]);
end

fields.payloadType = extractFirstField(payload, ["payloadType", "type", "kind"]);
end

function gpsField = extractGpsField(payload)
gpsField = [];

if ~isstruct(payload)
    return;
end

if isfield(payload, 'gps') && ~isempty(payload.gps)
    candidate = payload.gps;
    if ischar(candidate) || isstring(candidate)
        gpsField = candidate;
        return;
    end
    if isstruct(candidate)
        latValue = extractFirstField(candidate, ["latitude", "lat"]);
        lonValue = extractFirstField(candidate, ["longitude", "lon", "lng"]);
        if ~isempty(latValue) && ~isempty(lonValue)
            gpsField = sprintf('%.8f %.8f', double(latValue), double(lonValue));
            return;
        end
    end
end

if isfield(payload, 'position') && isstruct(payload.position)
    latValue = extractFirstField(payload.position, ["latitude", "lat"]);
    lonValue = extractFirstField(payload.position, ["longitude", "lon", "lng"]);
    if ~isempty(latValue) && ~isempty(lonValue)
        gpsField = sprintf('%.8f %.8f', double(latValue), double(lonValue));
        return;
    end
end

latValue = extractFirstField(payload, ["latitude", "lat"]);
lonValue = extractFirstField(payload, ["longitude", "lon", "lng"]);
if ~isempty(latValue) && ~isempty(lonValue)
    gpsField = sprintf('%.8f %.8f', double(latValue), double(lonValue));
end
end

function value = extractScalarValue(candidate)
value = [];

if isempty(candidate)
    return;
end

if isnumeric(candidate) && isscalar(candidate)
    value = candidate;
    return;
end

if isstring(candidate) || ischar(candidate)
    numericValue = str2double(string(candidate));
    if ~isnan(numericValue)
        value = numericValue;
    end
    return;
end

if ~isstruct(candidate)
    return;
end

for fieldName = ["value", "ppm", "amount"]
    charField = char(fieldName);
    if isfield(candidate, charField)
        value = extractScalarValue(candidate.(charField));
        if ~isempty(value)
            return;
        end
    end
end
end

function value = extractFirstField(sourceStruct, fieldNames)
value = [];

if isempty(sourceStruct) || ~isstruct(sourceStruct)
    return;
end

for fieldName = fieldNames
    charField = char(fieldName);
    if isfield(sourceStruct, charField)
        candidate = sourceStruct.(charField);
        if ~isempty(candidate)
            value = candidate;
            return;
        end
    end
end
end
