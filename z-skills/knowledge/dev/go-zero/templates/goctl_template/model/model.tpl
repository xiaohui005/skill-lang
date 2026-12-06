package {{.pkg}}
{{if .withCache}}
import (
	"context"
	"database/sql"

	"github.com/Masterminds/squirrel"
	"github.com/zeromicro/go-zero/core/stores/cache"
	"github.com/zeromicro/go-zero/core/stores/sqlx"
)
{{else}}
import (
	"context"
	"database/sql"

	"github.com/Masterminds/squirrel"
	"github.com/zeromicro/go-zero/core/stores/sqlx"
)
{{end}}
var _ {{.upperStartCamelObject}}Model = (*custom{{.upperStartCamelObject}}Model)(nil)

type (
	// {{.upperStartCamelObject}}Model is an interface to be customized, add more methods here,
	// and implement the added methods in custom{{.upperStartCamelObject}}Model.
	{{.upperStartCamelObject}}Model interface {
		{{.lowerStartCamelObject}}Model
		{{if not .withCache}}withSession(session sqlx.Session) {{.upperStartCamelObject}}Model{{end}}
	}

	custom{{.upperStartCamelObject}}Model struct {
		*default{{.upperStartCamelObject}}Model
	}
)

// New{{.upperStartCamelObject}}Model returns a model for the database table.
func New{{.upperStartCamelObject}}Model(conn sqlx.SqlConn{{if .withCache}}, c cache.CacheConf, opts ...cache.Option{{end}}) {{.upperStartCamelObject}}Model {
	return &custom{{.upperStartCamelObject}}Model{
		default{{.upperStartCamelObject}}Model: new{{.upperStartCamelObject}}Model(conn{{if .withCache}}, c, opts...{{end}}),
	}
}

{{if not .withCache}}
func (m *custom{{.upperStartCamelObject}}Model) withSession(session sqlx.Session) {{.upperStartCamelObject}}Model {
    return New{{.upperStartCamelObject}}Model(sqlx.NewSqlConnFromSession(session))
}
{{end}}

// ============================================================================
// Cache Key Hooks - Override these methods to add custom cache keys
// ============================================================================

// getExtraCacheKeysForInsert returns extra cache keys to invalidate on insert.
// Override this method in custom model to add custom cache keys.
func (m *custom{{.upperStartCamelObject}}Model) getExtraCacheKeysForInsert(data *{{.upperStartCamelObject}}) []string {
	return nil
}

// getExtraCacheKeysForUpdate returns extra cache keys to invalidate on update.
// Override this method in custom model to add custom cache keys.
func (m *custom{{.upperStartCamelObject}}Model) getExtraCacheKeysForUpdate(data *{{.upperStartCamelObject}}) []string {
	return nil
}

// getExtraCacheKeysForDelete returns extra cache keys to invalidate on delete.
// Override this method in custom model to add custom cache keys.
func (m *custom{{.upperStartCamelObject}}Model) getExtraCacheKeysForDelete(_ int64) []string {
	return nil
}

// ============================================================================
// Write Methods - Implement interface by calling internal methods with hooks
// ============================================================================

func (m *custom{{.upperStartCamelObject}}Model) Insert(ctx context.Context, data *{{.upperStartCamelObject}}) (sql.Result, error) {
	return m.insert(ctx, data, m.getExtraCacheKeysForInsert(data)...)
}

func (m *custom{{.upperStartCamelObject}}Model) BatchInsert(ctx context.Context, dataList []*{{.upperStartCamelObject}}, batchSize int) error {
	return m.batchInsert(ctx, dataList, batchSize, m.getExtraCacheKeysForInsert)
}

func (m *custom{{.upperStartCamelObject}}Model) Update(ctx context.Context, data *{{.upperStartCamelObject}}) error {
	return m.update(ctx, data, m.getExtraCacheKeysForUpdate(data)...)
}

func (m *custom{{.upperStartCamelObject}}Model) BatchUpdate(ctx context.Context, dataList []*{{.upperStartCamelObject}}) error {
	return m.batchUpdate(ctx, dataList, m.getExtraCacheKeysForUpdate)
}

func (m *custom{{.upperStartCamelObject}}Model) Delete(ctx context.Context, id int64) error {
	return m.delete(ctx, id, m.getExtraCacheKeysForDelete(id)...)
}

func (m *custom{{.upperStartCamelObject}}Model) BatchDelete(ctx context.Context, dataList []*{{.upperStartCamelObject}}) error {
	return m.batchDelete(ctx, dataList, m.getExtraCacheKeysForUpdate)
}

func (m *custom{{.upperStartCamelObject}}Model) BatchDeleteByRowBuilder(ctx context.Context, rb squirrel.SelectBuilder) error {
	return m.batchDeleteByRowBuilder(ctx, rb, m.getExtraCacheKeysForUpdate)
}
