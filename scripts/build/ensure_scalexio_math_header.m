function ensure_scalexio_math_header(installRoot)
% Keep the system math API available when DSRT adds acados/utils to -I.
header = fullfile(installRoot,'include','acados','utils','math.h');
assert(isfile(header),'ecu:SCALEXIOMathHeader','Missing header: %s',header);
text = fileread(header);
marker = 'ECU_SCALEXIO_SYSTEM_MATH_FORWARD';
if contains(text,marker), return; end
prefix = sprintf(['/* %s: DSRT may expose this directory as a flat include path. */\n' ...
    '#if defined(__GNUC__) && defined(__linux__)\n' ...
    '#include_next <math.h>\n' ...
    '#endif\n'],marker);
fid = fopen(header,'w');
assert(fid>=0,'ecu:SCALEXIOMathHeader','Cannot write %s',header);
cleanup = onCleanup(@() fclose(fid));
fwrite(fid,[prefix text],'char');
end
