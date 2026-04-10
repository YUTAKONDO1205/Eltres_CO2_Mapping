function timestamp = normalizePayloadTimestamp(rawTimestamp)
timestamp = NaT;

if isempty(rawTimestamp)
    return;
end

if isdatetime(rawTimestamp)
    timestamp = rawTimestamp;
    if isempty(timestamp.TimeZone)
        timestamp.TimeZone = 'local';
    end
    return;
end

if isnumeric(rawTimestamp) && isscalar(rawTimestamp)
    numericValue = double(rawTimestamp);
    if numericValue > 1e12
        timestamp = datetime(numericValue / 1000, 'ConvertFrom', 'posixtime', 'TimeZone', 'local');
        return;
    end

    if numericValue > 1e9
        timestamp = datetime(numericValue, 'ConvertFrom', 'posixtime', 'TimeZone', 'local');
        return;
    end

    if numericValue > 7e5
        timestamp = datetime(numericValue, 'ConvertFrom', 'datenum', 'TimeZone', 'local');
    end
    return;
end

timestampText = strtrim(string(rawTimestamp));
if strlength(timestampText) == 0
    return;
end

formatCandidates = [
    "yyyy-MM-dd'T'HH:mm:ss.SSSXXX"
    "yyyy-MM-dd'T'HH:mm:ssXXX"
    "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
    "yyyy-MM-dd'T'HH:mm:ss'Z'"
    "yyyy-MM-dd HH:mm:ss"
    "yyyy/MM/dd HH:mm:ss"
];

for formatCandidate = formatCandidates'
    try
        timestamp = datetime(timestampText, 'InputFormat', formatCandidate, 'TimeZone', 'local');
        return;
    catch
    end
end

try
    timestamp = datetime(timestampText, 'TimeZone', 'local');
catch
    timestamp = NaT;
end
