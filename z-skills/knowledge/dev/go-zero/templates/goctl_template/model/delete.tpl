func (m *default{{.upperStartCamelObject}}Model) delete(ctx context.Context, {{.lowerStartCamelPrimaryKey}} {{.dataType}}, extraCacheKeys ...string) error {
	{{if .withCache}}{{if .containsIndexCache}}data, err:=m.FindOne(ctx, {{.lowerStartCamelPrimaryKey}})
	if err!=nil{
		return err
	}

{{end}}	{{.keys}}
	cacheKeys := []string{ {{.keyValues}} }
	cacheKeys = append(cacheKeys, extraCacheKeys...)
    _, err {{if .containsIndexCache}}={{else}}:={{end}} m.ExecCtx(ctx, func(ctx context.Context, conn sqlx.SqlConn) (result sql.Result, err error) {
		query := fmt.Sprintf("delete from %s where {{.originalPrimaryKey}} = {{if .postgreSql}}$1{{else}}?{{end}}", m.table)
		session := m.getTransSession(ctx)
        if session != nil {
            return session.ExecCtx(ctx, query, {{.lowerStartCamelPrimaryKey}})
        }

		return conn.ExecCtx(ctx, query, {{.lowerStartCamelPrimaryKey}})
	}, cacheKeys...){{else}}query := fmt.Sprintf("delete from %s where {{.originalPrimaryKey}} = {{if .postgreSql}}$1{{else}}?{{end}}", m.table)
		_,err:=m.conn.ExecCtx(ctx, query, {{.lowerStartCamelPrimaryKey}}){{end}}
	return err
}
