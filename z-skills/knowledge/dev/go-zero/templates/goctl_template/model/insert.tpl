func (m *default{{.upperStartCamelObject}}Model) Transact(ctx context.Context,fn func(ctx context.Context,session sqlx.Session) error) error {
	{{if .withCache}}
	return m.TransactCtx(ctx,func(ctx context.Context,session sqlx.Session) error {
		ctx = context.WithValue(ctx, "TransSession", session)
		return fn(ctx, session)
	})
	{{else}}
	return m.conn.TransactCtx(ctx,func(ctx context.Context,session sqlx.Session) error {
		ctx = context.WithValue(ctx, "TransSession", session)
		return fn(ctx, session)
	})
	{{end}}
}

func (m *default{{.upperStartCamelObject}}Model) getTransSession(ctx context.Context) sqlx.Session {
	if session, ok := ctx.Value("TransSession").(sqlx.Session) ;ok {
		return session;
	}
	return nil
}

func (m *default{{.upperStartCamelObject}}Model) RowBuilder() squirrel.SelectBuilder {
	return squirrel.Select({{.lowerStartCamelObject}}Rows).From(m.table)
}

func (m *default{{.upperStartCamelObject}}Model) CountBuilder(field string) squirrel.SelectBuilder {
	return squirrel.Select("COUNT(" + field + ")").From(m.table)
}

func (m *default{{.upperStartCamelObject}}Model) SumBuilder(field string) squirrel.SelectBuilder {
	return squirrel.Select("IFNULL(SUM(" + field + "),0)").From(m.table)
}

func (m *default{{.upperStartCamelObject}}Model) FindCount(ctx context.Context, countBuilder squirrel.SelectBuilder) (int64, error) {
	query, values, err := countBuilder.ToSql()
	if err != nil {
		return 0, err
	}
	var resp int64
	err = m.QueryRowNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
		return resp, nil
	default:
		return 0, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) FindSum(ctx context.Context, sumBuilder squirrel.SelectBuilder) (float64, error) {
	query, values, err := sumBuilder.ToSql()
	if err != nil {
		return 0, err
	}
	var resp float64
	err = m.QueryRowNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
		return resp, nil
	default:
		return 0, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) FindOneByQuery(ctx context.Context, rowBuilder squirrel.SelectBuilder) (*{{.upperStartCamelObject}}, error) {
	query, values, err := rowBuilder.Limit(1).ToSql()
	if err != nil {
		return nil, err
	}

	var resp {{.upperStartCamelObject}}
	err = m.QueryRowNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
		return &resp, nil
	case sqlx.ErrNotFound:
		return nil, ErrNotFound
	default:
		return nil, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) FindAll(ctx context.Context, rowBuilder squirrel.SelectBuilder, orderBy string) ([]*{{.upperStartCamelObject}}, error) {
	if orderBy == "" {
		rowBuilder = rowBuilder.OrderBy("id DESC")
	} else {
		rowBuilder = rowBuilder.OrderBy(orderBy)
	}

	query, values, err := rowBuilder.ToSql()
	if err != nil {
		return nil, err
	}

	var resp []*{{.upperStartCamelObject}}
	err = m.QueryRowsNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
		return resp, nil
	case sqlx.ErrNotFound:
		return nil, ErrNotFound
	default:
		return nil, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) FindListByPage(ctx context.Context, rowBuilder squirrel.SelectBuilder, page, pageSize int64, orderBy string) ([]*{{.upperStartCamelObject}}, error) {
	if orderBy == "" {
		rowBuilder = rowBuilder.OrderBy("id DESC")
	} else {
		rowBuilder = rowBuilder.OrderBy(orderBy)
	}

	if page < 1 {
		page = 1
	}
	offset := (page - 1) * pageSize

	query, values, err := rowBuilder.Offset(uint64(offset)).Limit(uint64(pageSize)).ToSql()
	if err != nil {
		return nil, err
	}

	var resp []*{{.upperStartCamelObject}}
	err = m.QueryRowsNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
		return resp, nil
	case sqlx.ErrNotFound:
		return nil, ErrNotFound
	default:
		return nil, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) FindListByCursorPage(ctx context.Context, rowBuilder squirrel.SelectBuilder, cursorField string, lastCursorValue interface{}, isDesc bool, pageSize int64) (resp []*{{.upperStartCamelObject}}, hasNext bool, err error) {
	if isDesc {
		if lastCursorValue != nil && lastCursorValue.(int64) > 0 {
			rowBuilder = rowBuilder.Where(cursorField+" < ?", lastCursorValue)
		}
		rowBuilder = rowBuilder.OrderBy(cursorField + " DESC")
	} else {
		if lastCursorValue != nil {
			rowBuilder = rowBuilder.Where(cursorField+" > ?", lastCursorValue)
		}
		rowBuilder = rowBuilder.OrderBy(cursorField + " ASC")
	}

	query, values, err := rowBuilder.Limit(uint64(pageSize)).ToSql()
	if err != nil {
		return nil, false, err
	}

	err = m.QueryRowsNoCacheCtx(ctx, &resp, query, values...)
	switch err {
	case nil:
        if len(resp) == int(pageSize) {
            hasNext = true
        }
		return resp, hasNext, nil
	case sqlx.ErrNotFound:
		return nil, false, ErrNotFound
	default:
		return nil, false, err
	}
}

func (m *default{{.upperStartCamelObject}}Model) insert(ctx context.Context, data *{{.upperStartCamelObject}}, extraCacheKeys ...string) (sql.Result,error) {
	{{if .withCache}}{{.keys}}
	cacheKeys := []string{ {{.keyValues}} }
	cacheKeys = append(cacheKeys, extraCacheKeys...)
    ret, err := m.ExecCtx(ctx, func(ctx context.Context, conn sqlx.SqlConn) (result sql.Result, err error) {
		query := fmt.Sprintf("insert into %s (%s) values ({{.expression}})", m.table, {{.lowerStartCamelObject}}RowsExpectAutoSet)
		session := m.getTransSession(ctx)
		if session != nil {
			return session.ExecCtx(ctx, query, {{.expressionValues}})
		}
		return conn.ExecCtx(ctx, query, {{.expressionValues}})
	}, cacheKeys...){{else}}query := fmt.Sprintf("insert into %s (%s) values ({{.expression}})", m.table, {{.lowerStartCamelObject}}RowsExpectAutoSet)

	session := m.getTransSession(ctx)
	if session != nil {
		return session.ExecCtx(ctx, query, {{.expressionValues}})
	}
	ret,err:=m.conn.ExecCtx(ctx, query, {{.expressionValues}}){{end}}
	return ret,err
}

func (m *default{{.upperStartCamelObject}}Model) batchInsert(ctx context.Context, dataList []*{{.upperStartCamelObject}}, batchSize int, cacheKeyFn func(*{{.upperStartCamelObject}}) []string) error {
	if len(dataList) == 0 {
		return nil
	}
	if batchSize <= 0 {
		batchSize = default{{.upperStartCamelObject}}BatchSize
	}

	return m.Transact(ctx, func(ctx context.Context, session sqlx.Session) error {
		for i := 0; i < len(dataList); i += batchSize {
			end := i + batchSize
			if end > len(dataList) {
				end = len(dataList)
			}
			batch := dataList[i:end]

			if err := m.batchInsertChunk(ctx, session, batch, cacheKeyFn); err != nil {
				return err
			}
		}
		return nil
	})
}

func (m *default{{.upperStartCamelObject}}Model) batchInsertChunk(ctx context.Context, session sqlx.Session, batch []*{{.upperStartCamelObject}}, cacheKeyFn func(*{{.upperStartCamelObject}}) []string) error {
	if len(batch) == 0 {
		return nil
	}

	// 计算字段数量
	fieldCount := strings.Count({{.lowerStartCamelObject}}RowsExpectAutoSet, ",") + 1
	// 构建单行占位符
	singlePlaceholder := strings.TrimSuffix(strings.Repeat("?,", fieldCount), ",")

	valueStrings := make([]string, 0, len(batch))
	valueArgs := make([]interface{}, 0, len(batch)*fieldCount)

	for _, data := range batch {
		valueStrings = append(valueStrings, "("+singlePlaceholder+")")
		valueArgs = append(valueArgs, {{.expressionValues}})
	}

	query := fmt.Sprintf("INSERT INTO %s (%s) VALUES %s",
		m.table, {{.lowerStartCamelObject}}RowsExpectAutoSet, strings.Join(valueStrings, ","))

	{{if .withCache}}
	// 收集所有缓存 Key
	var cacheKeys []string
	for _, data := range batch {
		cacheKeys = append(cacheKeys, m.collectCacheKeys(data)...)
		if cacheKeyFn != nil {
			cacheKeys = append(cacheKeys, cacheKeyFn(data)...)
		}
	}

	_, err := m.ExecCtx(ctx, func(ctx context.Context, conn sqlx.SqlConn) (sql.Result, error) {
		return session.ExecCtx(ctx, query, valueArgs...)
	}, cacheKeys...)
	return err
	{{else}}
	_, err := session.ExecCtx(ctx, query, valueArgs...)
	return err
	{{end}}
}

{{if .withCache}}
func (m *default{{.upperStartCamelObject}}Model) collectCacheKeys(data *{{.upperStartCamelObject}}) []string {
	{{.keys}}
	return []string{ {{.keyValues}} }
}

func (m *default{{.upperStartCamelObject}}Model) DelCacheCtx(ctx context.Context, keys ...string) error {
	return m.DelCache(keys...)
}
{{else}}
func (m *default{{.upperStartCamelObject}}Model) collectCacheKeys(data *{{.upperStartCamelObject}}) []string {
	return nil
}

func (m *default{{.upperStartCamelObject}}Model) DelCacheCtx(ctx context.Context, keys ...string) error {
	return nil
}
{{end}}
