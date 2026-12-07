function digestText = file_sha256(filePath)
%FILE_SHA256 Compatibility API for the shared streaming file checksum.
    digestText = ecu.io.fileSha256(filePath);
end
