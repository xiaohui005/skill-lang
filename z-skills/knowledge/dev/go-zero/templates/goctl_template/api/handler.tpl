package {{.PkgName}}

import (
	"net/http"
	"__MODULE__/internal/responsex"
    {{if .RequestType}}
    "github.com/zeromicro/go-zero/rest/httpx"
    {{end}}
	{{.ImportPackages}}
)

{{if .HasDoc}}{{.Doc}}{{end}}
func {{.HandlerName}}(svcCtx *svc.ServiceContext) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		{{if .HasRequest}}var req types.{{.RequestType}}
		if err := httpx.Parse(r, &req); err != nil {
			responsex.ParamErrorResponse(r, w, err)
			return
		}
		validateErr := svcCtx.Validate.ValidateStruct(&req)
        if validateErr != nil {
            responsex.ParamErrorResponse(r, w, validateErr)
            return
        }
		{{end}}
		l := {{.LogicName}}.New{{.LogicType}}(r.Context(), svcCtx)
		{{if .HasResp}}resp, {{end}}err := l.{{.Call}}({{if .HasRequest}}&req{{end}})
		{{if .HasResp}}responsex.HttpResponse(r, w, resp, err){{else}}responsex.Response(r, w, nil, err){{end}}
	}
}
