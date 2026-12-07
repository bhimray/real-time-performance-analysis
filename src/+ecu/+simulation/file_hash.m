function hash = file_hash(filePath)
%FILE_HASH Compatibility API for the shared streaming file checksum.
    hash = ecu.io.fileSha256(filePath);
end
