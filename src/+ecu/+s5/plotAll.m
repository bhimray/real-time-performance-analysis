function plotAll(options)
%PLOTALL Export the saved campaign figures and every negative paired case.
data = load(fullfile(options.Root,"tables","coupling_dataset.mat"));
assert(isequaln(data.Selection,ecu.s5.readSelection(options)), 'Stale processed campaign.');
for kind = ["binding","magnitude","signed","input","speed","distance","references","propagation","sustained"]
    fig = ecu.s5.plotResult(data,kind,options);
    publishFigure(fig,options,kind,kind);
end
for id = unique(data.Curves.RecordID)'
    fig = ecu.s5.plotResult(data,"curves",options,RecordID=id);
    publishFigure(fig,options,"coupling",id);
end
for i = 1:height(data.Negative)
    row = data.Negative(i,:);
    fig = ecu.s5.plotResult(data,"curves",options,RecordID=row.RecordID,Cap=row.PriorCap, ...
        Variant=row.Variant,Length=row.Length,Offset=row.Offset);
    name = row.RecordID+"_"+row.Variant+"_c"+row.PriorCap+"_k"+row.Offset+"_length"+row.Length;
    publishFigure(fig,options,"negative_cases",name);
end
end

function publishFigure(fig,options,group,name)
folder = fullfile(options.Root,"figures",group);
if ~isfolder(folder)
    mkdir(folder);
end
cleanup = onCleanup(@() close(fig));
for extension = options.Export
    file = fullfile(folder,name+"."+extension);
    switch extension
        case "pdf"
            exportgraphics(fig,file,ContentType="vector");
        case "png"
            exportgraphics(fig,file,Resolution=300);
        case "fig"
            savefig(fig,file);
        otherwise
            error('Unsupported export type %s.',extension);
    end
end
end
