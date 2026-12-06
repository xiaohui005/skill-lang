package main

import (
	"flag"
	"fmt"

	{{.imports}}

	"github.com/zeromicro/go-zero/core/conf"
	"github.com/zeromicro/go-zero/core/logx"
	"github.com/zeromicro/go-zero/core/service"
	"github.com/zeromicro/go-zero/core/stores/sqlx"
	"github.com/zeromicro/go-zero/zrpc"
	"google.golang.org/grpc"
	"google.golang.org/grpc/reflection"
)

var configFile = flag.String("f", "etc/{{.serviceName}}.yaml", "the config file")

func main() {
	flag.Parse()

	var c config.Config
	conf.MustLoad(*configFile, &c, conf.UseEnv())
	ctx := svc.NewServiceContext(c)

	s := zrpc.MustNewServer(c.RpcServerConf, func(grpcServer *grpc.Server) {
{{range .serviceNames}}       {{.Pkg}}.Register{{.GRPCService}}Server(grpcServer, {{.ServerPkg}}.New{{.Service}}Server(ctx))
{{end}}
		switch c.Mode {
		case service.DevMode, service.TestMode:
			// 开发和测试环境开启反射
			reflection.Register(grpcServer)
			// 关闭统计日志
			logx.DisableStat()
		case service.ProMode, service.PreMode:
			// 关闭sql查询日志，但保留慢查询日志
			sqlx.DisableStmtLog()
		}
	})
	defer s.Stop()

	// 将错误转换为grpc状态
	s.AddUnaryInterceptors(rpcx.ConvertErrorToGrpcStatusInterceptor())
	fmt.Printf("Starting rpc server at %s...\n", c.ListenOn)
	s.Start()
}
