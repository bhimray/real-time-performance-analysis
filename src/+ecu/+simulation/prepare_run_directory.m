function [directory, lockCleanup] = prepare_run_directory(root, identity)
%PREPARE_RUN_DIRECTORY Create an immutable run while locking the settings identity.
% The exclusive lock lives outside the output directory for the entire run.
if ~isfolder(root)
    mkdir(root);
end
root = char(java.io.File(char(root)).getCanonicalPath());
directory = fullfile(root,[identity.id '__' char(java.util.UUID.randomUUID())]);
lockPath = fullfile(root,[identity.id,'.lock']);
lock = java.io.File(lockPath);
assert(lock.createNewFile(),'ecu:RunDirectoryBusy', ...
    'Experiment is already running, or has a stale lock: %s',lockPath);
lockCleanup = onCleanup(@() delete_lock(lockPath));
identityFile = fullfile(directory,'metadata','identity.json');
assert(~isfolder(directory),'ecu:RunIdentityCollision','Run already exists: %s',directory);
mkdir(fullfile(directory,'data'));
mkdir(fullfile(directory,'metadata'));
ecu.simulation.write_json(identityFile,identity);
end

function delete_lock(path)
if isfile(path)
    delete(path);
end
end
