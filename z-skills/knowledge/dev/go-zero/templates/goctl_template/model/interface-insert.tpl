TableName() string

Transact(ctx context.Context,fn func(context context.Context,session sqlx.Session) error) error
RowBuilder() squirrel.SelectBuilder
CountBuilder(field string) squirrel.SelectBuilder
SumBuilder(field string) squirrel.SelectBuilder

FindCount(ctx context.Context, countBuilder squirrel.SelectBuilder) (int64, error)
FindSum(ctx context.Context, sumBuilder squirrel.SelectBuilder) (float64, error)
FindOneByQuery(ctx context.Context, rowBuilder squirrel.SelectBuilder) (*{{.upperStartCamelObject}}, error)
FindAll(ctx context.Context, rowBuilder squirrel.SelectBuilder, orderBy string) ([]*{{.upperStartCamelObject}}, error)
FindListByPage(ctx context.Context, rowBuilder squirrel.SelectBuilder, page, pageSize int64, orderBy string) ([]*{{.upperStartCamelObject}}, error)
FindListByCursorPage(ctx context.Context, rowBuilder squirrel.SelectBuilder, cursorField string, lastCursorValue interface{}, isDesc bool, pageSize int64) (resp []*{{.upperStartCamelObject}}, hasNext bool, err error)

Insert(ctx context.Context, data *{{.upperStartCamelObject}}) (sql.Result,error)
BatchInsert(ctx context.Context, dataList []*{{.upperStartCamelObject}}, batchSize int) error
DelCacheCtx(ctx context.Context, keys ...string) error
