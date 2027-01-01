function checkpoint(file, artifact)
%CHECKPOINT Publish only after MATLAB finishes writing the complete MAT file.
folder = fileparts(file);
if ~isfolder(folder)
    mkdir(folder);
end
temporary = string(tempname(folder)) + ".mat";
% Level 5 avoids HDF5 overhead for thousands of tiny acados stage cells.
save(temporary, 'artifact', '-v7');
movefile(temporary, file, 'f');
end
