func (m *default{{.upperStartCamelObject}}Model) update(ctx context.Context, {{if .containsIndexCache}}newData{{else}}data{{end}} *{{.upperStartCamelObject}}, extraCacheKeys ...string) error {
	{{if .withCache}}{{if .containsIndexCache}}data, err:=m.FindOne(ctx, newData.{{.upperStartCamelPrimaryKey}})
	if err!=nil{
		return err
	}

{{end}}	{{.keys}}
	cacheKeys := []string{ {{.keyValues}} }
	cacheKeys = append(cacheKeys, extraCacheKeys...)
    _, {{if .containsIndexCache}}err{{else}}err:{{end}}= m.ExecCtx(ctx, func(ctx context.Context, conn sqlx.SqlConn) (result sql.Result, err error) {
		query := fmt.Sprintf("update %s set %s where {{.originalPrimaryKey}} = {{if .postgreSql}}$1{{else}}?{{end}}", m.table, {{.lowerStartCamelObject}}RowsWithPlaceHolder)
		session := m.getTransSession(ctx)
		if session != nil {
			return session.ExecCtx(ctx, query, {{.expressionValues}})
		}
		return conn.ExecCtx(ctx, query, {{.expressionValues}})
	}, cacheKeys...){{else}}query := fmt.Sprintf("update %s set %s where {{.originalPrimaryKey}} = {{if .postgreSql}}$1{{else}}?{{end}}", m.table, {{.lowerStartCamelObject}}RowsWithPlaceHolder)
    session := m.getTransSession(ctx)
	if session != nil {
		_,err:=session.ExecCtx(ctx, query, {{.expressionValues}})
		return err
	}
    _,err:=m.conn.ExecCtx(ctx, query, {{.expressionValues}}){{end}}
	return err
}

func (m *default{{.upperStartCamelObject}}Model) batchUpdate(ctx context.Context, dataList []*{{.upperStartCamelObject}}, cacheKeyFn func(*{{.upperStartCamelObject}}) []string) error {
	return m.Transact(ctx, func(ctx context.Context, session sqlx.Session) error {
		for _, item := range dataList {
			var extraKeys []string
			if cacheKeyFn != nil {
				extraKeys = cacheKeyFn(item)
			}
			if err := m.update(ctx, item, extraKeys...); err != nil {
				return err
			}
		}
		return nil
	})
}

func (m *default{{.upperStartCamelObject}}Model) batchDelete(ctx context.Context, dataList []*{{.upperStartCamelObject}}, cacheKeyFn func(*{{.upperStartCamelObject}}) []string) error {
	return m.Transact(ctx, func(ctx context.Context, session sqlx.Session) error {
		for _, item := range dataList {
			var extraKeys []string
			if cacheKeyFn != nil {
				extraKeys = cacheKeyFn(item)
			}
			if err := m.delete(ctx, item.{{.upperStartCamelPrimaryKey}}, extraKeys...); err != nil {
				return err
			}
		}
		return nil
	})
}

func (m *default{{.upperStartCamelObject}}Model) batchDeleteByRowBuilder(ctx context.Context, rb squirrel.SelectBuilder, cacheKeyFn func(*{{.upperStartCamelObject}}) []string) error {
	dataList, err := m.FindAll(ctx, rb, "")
	if err != nil {
		return err
	}
	return m.batchDelete(ctx, dataList, cacheKeyFn)
}
