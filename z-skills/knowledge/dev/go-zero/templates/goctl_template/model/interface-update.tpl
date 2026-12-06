Update(ctx context.Context, {{if .containsIndexCache}}newData{{else}}data{{end}} *{{.upperStartCamelObject}}) error
BatchUpdate(ctx context.Context, dataList []*{{.upperStartCamelObject}}) error
BatchDelete(ctx context.Context, dataList []*{{.upperStartCamelObject}}) error
BatchDeleteByRowBuilder(ctx context.Context, rb squirrel.SelectBuilder) error
