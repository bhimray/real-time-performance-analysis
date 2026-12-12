"""Inspect existing application type information without opening projects or starting apps."""


def inspect_running_applications():
    from win32com.client import GetActiveObject

    results = {}
    for name in ("ModelDesk.Application", "ControlDeskNG.Application"):
        application = GetActiveObject(name)
        info = application._oleobj_.GetTypeInfo()
        attribute = info.GetTypeAttr()
        members = []
        for index in range(attribute[8]):
            description = info.GetFuncDesc(index)
            members.append(list(info.GetNames(description[0])))
        results[name] = {"interface": info.GetDocumentation(-1)[0], "members": members}
    return results
