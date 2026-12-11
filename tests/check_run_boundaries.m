function report = check_run_boundaries()
%CHECK_RUN_BOUNDARIES Test lifecycle transitions against independent criteria.
clear ecu.control.run_lifecycle
[tick,~,reset,running,id,ack,valid]=ecu.control.run_lifecycle(0,false,true,0,0,0);
assert(tick==0 && reset && ~running && id==1 && ~ack && ~valid);
[tick,~,reset,running,id,ack,valid]=ecu.control.run_lifecycle(.05,false,true,1,0,1);
assert(tick==0 && ~reset && running && id==1 && ~ack && ~valid);
[tick,~,~,running,~,~,valid]=ecu.control.run_lifecycle(.1,false,true,0,1,99);
assert(tick==1 && running && ~valid,'Accepted result from another run.');
[~,~,reset,running,id,ack,valid]=ecu.control.run_lifecycle(.15,true,false,1,1,1);
assert(reset && ~running && id==2 && ~ack && ~valid, ...
    'Accepted acknowledgement/results from the previous run.');
[~,~,reset,running,id,ack,valid]=ecu.control.run_lifecycle(.2,true,false,1,0,2);
assert(reset && ~running && id==2 && ack && ~valid);
[~,~,reset,running,id,ack,~]=ecu.control.run_lifecycle(.25,true,false,1,0,2);
assert(reset && ~running && id==2 && ack,'Held reset changed run repeatedly.');
[~,~,reset,running,~,ack,~]=ecu.control.run_lifecycle(.3,false,false,1,0,2);
assert(reset && ~running && ~ack,'Reset release started a solve while disabled.');
[tick,origin,reset,running,id,ack,valid]=ecu.control.run_lifecycle(.35,false,true,1,0,2);
assert(tick==0 && origin==.35 && ~reset && running && id==2 && ~ack && ~valid);
[tick,~,reset,running,id,ack,valid]=ecu.control.run_lifecycle(0,false,true,0,1,2);
assert(tick==0 && reset && ~running && id==3 && ~ack && ~valid, ...
    'Clock restart reused the preceding run.');
initial=[1;2;3];
[command,usable]=ecu.control.run_command(ones(205,1),ones(120,1),0,true, ...
    [100;200;300],-9000*ones(3,1),9000*ones(3,1),true,initial);
assert(isequal(command,initial) && ~usable,'Reset retained the old held command.');
report=struct('startup_handshake',true,'reject_foreign_results',true, ...
    'reject_old_ack',true,'held_reset',true,'ready_does_not_solve',true, ...
    'restart_at_tick_zero',true,'clock_restart_resets',true,'held_command_reset',true);
disp(report);
clear ecu.control.run_lifecycle
end
