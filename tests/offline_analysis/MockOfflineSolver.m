classdef MockOfflineSolver < handle
    %MOCKOFFLINESOLVER Small contract double; never used for scientific results.
    properties
        ResetCount = 0
        X
        U
        Cap = 1
        Parameters
        LowerBounds
        UpperBounds
        InitialState
        SolvedCaps = []
    end
    methods
        function reset(obj)
            obj.ResetCount=obj.ResetCount+1;
            obj.X=[]; obj.U=[]; obj.Parameters=[];
            obj.LowerBounds=[]; obj.UpperBounds=[];
        end
        function set(obj,field,value,stage)
            switch field
                case 'p', obj.Parameters(:,stage+1)=value;
                case 'constr_lh', obj.LowerBounds(:,stage+1)=value;
                case 'constr_uh', obj.UpperBounds(:,stage+1)=value;
                case 'constr_x0', obj.InitialState=value;
                case {'cost_y_ref','constr_lbu','constr_ubu'} % Fixed stage data.
                case 'init_x', obj.X=value;
                case 'init_u', obj.U=value;
                case 'nlp_solver_max_iter', obj.Cap=value;
                otherwise, error('Unexpected setter: %s',field);
            end
        end
        function solve(obj)
            assert(~isempty(obj.X) && ~isempty(obj.U));
            obj.SolvedCaps(end+1)=obj.Cap;
            if obj.Cap==13, error('mock:ExpectedFailure','Intentional test exception.'); end
        end
        function value=get(obj,field,varargin)
            switch field
                case 'status', value=2;
                case 'sqp_iter', value=1;
                case {'time_tot','time_qp_sol','time_lin'}, value=0.001;
                case 'x', value=obj.X;
                case 'u', value=obj.U;
                case 'stat', value=[0 1 2 3 4 0 0;1 .1 .2 .3 .4 0 2];
                case {'sl','su'}, value=zeros(5,1);
                case 'lam', value=zeros(36,1);
                otherwise, error('Unexpected getter: %s',field);
            end
        end
        function value=get_cost(~), value=1; end
    end
end
