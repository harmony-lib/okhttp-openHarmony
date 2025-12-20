"""
多协议代理服务器
支持: SOCKS5, HTTP, HTTPS 代理
"""

import socket
import threading
import select
import struct
import logging
import base64
from enum import IntEnum

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


class Socks5State(IntEnum):
    """SOCKS5 协议状态"""
    INIT = 0
    AUTH = 1
    REQUEST = 2
    ESTABLISHED = 3


class ProxyServer:
    """多协议代理服务器"""
    
    def __init__(self, host='0.0.0.0', socks5_port=1080, socks5_auth_port=1081,
                 http_port=9200, http_auth_port=9201):
        self.host = host
        self.socks5_port = socks5_port  # SOCKS5 无认证端口
        self.socks5_auth_port = socks5_auth_port  # SOCKS5 带认证端口
        self.http_port = http_port  # HTTP 无认证端口
        self.http_auth_port = http_auth_port  # HTTP 带认证端口
        self.buffer_size = 8192
        self.running = False
        # 代理认证 (固定用户名密码)
        self.username = 'admin'
        self.password = '123456'
        # 兼容旧属性名
        self.http_username = self.username
        self.http_password = self.password
        
    def start(self):
        """启动代理服务器"""
        self.running = True
        
        # 启动 SOCKS5 代理 (无认证)
        socks5_thread = threading.Thread(
            target=self._start_socks5_server,
            args=(self.socks5_port, False),
            daemon=True
        )
        socks5_thread.start()
        
        # 启动 SOCKS5 代理 (带认证)
        socks5_auth_thread = threading.Thread(
            target=self._start_socks5_server,
            args=(self.socks5_auth_port, True),
            daemon=True
        )
        socks5_auth_thread.start()
        
        # 启动 HTTP/HTTPS 代理 (无认证)
        http_thread = threading.Thread(
            target=self._start_http_server,
            args=(self.http_port, False),
            daemon=True
        )
        http_thread.start()
        
        # 启动 HTTP/HTTPS 代理 (带认证)
        http_auth_thread = threading.Thread(
            target=self._start_http_server,
            args=(self.http_auth_port, True),
            daemon=True
        )
        http_auth_thread.start()
        
        logger.info(f"SOCKS5 代理服务器 (无认证) 运行在 {self.host}:{self.socks5_port}")
        logger.info(f"SOCKS5 代理服务器 (需认证) 运行在 {self.host}:{self.socks5_auth_port}")
        logger.info(f"HTTP/HTTPS 代理服务器 (无认证) 运行在 {self.host}:{self.http_port}")
        logger.info(f"HTTP/HTTPS 代理服务器 (需认证) 运行在 {self.host}:{self.http_auth_port}")
        
        try:
            # 保持主线程运行
            while self.running:
                threading.Event().wait(1)
        except KeyboardInterrupt:
            logger.info("正在关闭代理服务器...")
            self.running = False

    # ==================== SOCKS5 代理实现 ====================
    
    def _start_socks5_server(self, port, require_auth):
        """启动 SOCKS5 服务器"""
        server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        server.bind((self.host, port))
        server.listen(100)
        
        auth_label = "需认证" if require_auth else "无认证"
        
        while self.running:
            try:
                server.settimeout(1.0)
                try:
                    client_socket, addr = server.accept()
                    logger.info(f"[SOCKS5-{port}] 新连接来自 {addr} ({auth_label})")
                    thread = threading.Thread(
                        target=self._handle_socks5_client,
                        args=(client_socket, addr, require_auth),
                        daemon=True
                    )
                    thread.start()
                except socket.timeout:
                    continue
            except Exception as e:
                if self.running:
                    logger.error(f"[SOCKS5-{port}] 服务器错误: {e}")
    
    def _handle_socks5_client(self, client_socket, addr, require_auth=False):
        """处理 SOCKS5 客户端连接"""
        try:
            # 1. 握手阶段 - 接收客户端支持的认证方法
            header = client_socket.recv(2)
            if len(header) < 2:
                return
            
            version, nmethods = struct.unpack('!BB', header)
            if version != 5:
                logger.warning(f"[SOCKS5] 不支持的版本: {version}")
                return
            
            methods = client_socket.recv(nmethods)
            
            if require_auth:
                # 需要用户名/密码认证 (0x02)
                if 0x02 not in methods:
                    # 客户端不支持用户名/密码认证
                    client_socket.send(struct.pack('!BB', 5, 0xFF))  # 无可接受的方法
                    logger.warning(f"[SOCKS5] 客户端不支持用户名/密码认证")
                    return
                
                # 告诉客户端使用用户名/密码认证
                client_socket.send(struct.pack('!BB', 5, 0x02))
                
                # 进行用户名/密码认证 (RFC 1929)
                if not self._socks5_authenticate(client_socket, addr):
                    return
            else:
                # 无认证方式 (0x00)
                client_socket.send(struct.pack('!BB', 5, 0))
            
            # 2. 请求阶段
            request = client_socket.recv(4)
            if len(request) < 4:
                return
            
            version, cmd, _, atyp = struct.unpack('!BBBB', request)
            
            if cmd != 1:  # 只支持 CONNECT 命令
                self._socks5_reply(client_socket, 7)  # 不支持的命令
                return
            
            # 解析目标地址
            target_addr, target_port = self._parse_socks5_address(client_socket, atyp)
            if target_addr is None:
                self._socks5_reply(client_socket, 8)  # 地址类型不支持
                return
            
            logger.info(f"[SOCKS5] 连接到 {target_addr}:{target_port}")
            
            # 3. 连接目标服务器
            try:
                remote_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
                remote_socket.settimeout(10)
                remote_socket.connect((target_addr, target_port))
                remote_socket.settimeout(None)
                
                # 发送成功响应
                self._socks5_reply(client_socket, 0)
                
                # 4. 转发数据
                self._relay_data(client_socket, remote_socket)
                
            except socket.error as e:
                logger.error(f"[SOCKS5] 连接目标失败: {e}")
                self._socks5_reply(client_socket, 5)  # 连接被拒绝
                
        except Exception as e:
            logger.error(f"[SOCKS5] 处理客户端错误: {e}")
        finally:
            client_socket.close()
    
    def _parse_socks5_address(self, sock, atyp):
        """解析 SOCKS5 地址"""
        try:
            if atyp == 1:  # IPv4
                addr_data = sock.recv(4)
                target_addr = socket.inet_ntoa(addr_data)
            elif atyp == 3:  # 域名
                domain_len = sock.recv(1)[0]
                target_addr = sock.recv(domain_len).decode('utf-8')
            elif atyp == 4:  # IPv6
                addr_data = sock.recv(16)
                target_addr = socket.inet_ntop(socket.AF_INET6, addr_data)
            else:
                return None, None
            
            port_data = sock.recv(2)
            target_port = struct.unpack('!H', port_data)[0]
            
            return target_addr, target_port
        except:
            return None, None
    
    def _socks5_reply(self, sock, rep):
        """发送 SOCKS5 响应"""
        reply = struct.pack('!BBBB', 5, rep, 0, 1)  # VER, REP, RSV, ATYP
        reply += socket.inet_aton('0.0.0.0')  # BND.ADDR
        reply += struct.pack('!H', 0)  # BND.PORT
        sock.send(reply)
    
    def _socks5_authenticate(self, client_socket, addr):
        """SOCKS5 用户名/密码认证 (RFC 1929)"""
        try:
            # 接收认证请求
            # +----+------+----------+------+----------+
            # |VER | ULEN |  UNAME   | PLEN |  PASSWD  |
            # +----+------+----------+------+----------+
            # | 1  |  1   | 1 to 255 |  1   | 1 to 255 |
            # +----+------+----------+------+----------+
            
            auth_header = client_socket.recv(2)
            if len(auth_header) < 2:
                return False
            
            auth_version, ulen = struct.unpack('!BB', auth_header)
            if auth_version != 1:  # 认证协议版本必须是 1
                logger.warning(f"[SOCKS5] 不支持的认证版本: {auth_version}")
                client_socket.send(struct.pack('!BB', 1, 1))  # 认证失败
                return False
            
            username = client_socket.recv(ulen).decode('utf-8')
            
            plen_data = client_socket.recv(1)
            if len(plen_data) < 1:
                return False
            plen = plen_data[0]
            
            password = client_socket.recv(plen).decode('utf-8')
            
            logger.debug(f"[SOCKS5] 收到认证: 用户名='{username}'")
            
            # 验证用户名密码
            if username == self.username and password == self.password:
                # 认证成功
                client_socket.send(struct.pack('!BB', 1, 0))  # VER=1, STATUS=0 (成功)
                logger.info(f"[SOCKS5] 用户 '{username}' 认证成功 来自 {addr}")
                return True
            else:
                # 认证失败
                client_socket.send(struct.pack('!BB', 1, 1))  # VER=1, STATUS=1 (失败)
                logger.warning(f"[SOCKS5] 用户 '{username}' 认证失败 来自 {addr}")
                return False
                
        except Exception as e:
            logger.error(f"[SOCKS5] 认证错误: {e}")
            try:
                client_socket.send(struct.pack('!BB', 1, 1))
            except:
                pass
            return False

    # ==================== HTTP/HTTPS 代理实现 ====================
    
    def _start_http_server(self, port, require_auth):
        """启动 HTTP/HTTPS 代理服务器"""
        server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        server.bind((self.host, port))
        server.listen(100)
        
        auth_label = "需认证" if require_auth else "无认证"
        
        while self.running:
            try:
                server.settimeout(1.0)
                try:
                    client_socket, addr = server.accept()
                    logger.info(f"[HTTP-{port}] 新连接来自 {addr} ({auth_label})")
                    thread = threading.Thread(
                        target=self._handle_http_client,
                        args=(client_socket, addr, require_auth),
                        daemon=True
                    )
                    thread.start()
                except socket.timeout:
                    continue
            except Exception as e:
                if self.running:
                    logger.error(f"[HTTP-{port}] 服务器错误: {e}")
    
    def _handle_http_client(self, client_socket, addr, require_auth=False):
        """处理 HTTP/HTTPS 客户端连接"""
        try:
            # 接收请求
            request = b''
            client_socket.settimeout(10)
            
            while True:
                chunk = client_socket.recv(self.buffer_size)
                request += chunk
                if b'\r\n\r\n' in request or not chunk:
                    break
            
            if not request:
                return
            
            # 验证认证（如果启用）
            if require_auth:
                if not self._check_http_auth(request):
                    logger.warning(f"[HTTP] 认证失败来自 {addr}")
                    self._send_auth_required(client_socket)
                    return
            
            # 解析请求
            first_line = request.split(b'\r\n')[0].decode('utf-8', errors='ignore')
            parts = first_line.split()
            
            if len(parts) < 2:
                return
            
            method = parts[0]
            url = parts[1]
            
            if method == 'CONNECT':
                # HTTPS 隧道
                self._handle_https_tunnel(client_socket, url, request)
            else:
                # HTTP 代理
                self._handle_http_proxy(client_socket, method, url, request)
                
        except Exception as e:
            logger.error(f"[HTTP] 处理客户端错误: {e}")
        finally:
            client_socket.close()
    
    def _check_http_auth(self, request):
        """检查 HTTP 代理认证"""
        try:
            # 查找 Proxy-Authorization 头
            lines = request.split(b'\r\n')
            for line in lines:
                if line.lower().startswith(b'proxy-authorization:'):
                    auth_value = line.split(b':', 1)[1].strip()
                    if auth_value.lower().startswith(b'basic '):
                        # 解码 Base64 凭证
                        encoded_creds = auth_value[6:].strip()
                        logger.debug(f"[HTTP] 收到认证凭证: {encoded_creds}")
                        decoded_creds = base64.b64decode(encoded_creds).decode('utf-8')
                        username, password = decoded_creds.split(':', 1)
                        logger.debug(f"[HTTP] 解析用户名: '{username}', 密码: '{password}'")
                        
                        if username == self.http_username and password == self.http_password:
                            logger.info(f"[HTTP] 用户 '{username}' 认证成功")
                            return True
                        else:
                            logger.warning(f"[HTTP] 用户名或密码错误: '{username}'")
            return False
        except Exception as e:
            logger.error(f"[HTTP] 认证解析错误: {e}")
            return False
    
    def _send_auth_required(self, client_socket):
        """发送 407 需要代理认证响应"""
        response = (
            b'HTTP/1.1 407 Proxy Authentication Required\r\n'
            b'Proxy-Authenticate: Basic realm="Proxy Server"\r\n'
            b'Content-Type: text/html\r\n'
            b'Content-Length: 39\r\n'
            b'\r\n'
            b'<html><body>Auth Required</body></html>'
        )
        client_socket.send(response)
    
    def _handle_https_tunnel(self, client_socket, url, request):
        """处理 HTTPS CONNECT 隧道"""
        remote_socket = None
        try:
            # 解析目标地址
            if ':' in url:
                host, port = url.split(':')
                port = int(port)
            else:
                host = url
                port = 443
            
            logger.info(f"[HTTPS] 建立隧道到 {host}:{port}")
            
            # 连接目标服务器
            remote_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            remote_socket.settimeout(10)
            remote_socket.connect((host, port))
            remote_socket.settimeout(None)
            
            # 发送连接成功响应
            client_socket.send(b'HTTP/1.1 200 Connection Established\r\n\r\n')
            
            # 转发数据
            self._relay_data(client_socket, remote_socket)
            
        except socket.error as e:
            logger.error(f"[HTTPS] 隧道连接错误: {e}")
            # 只有在还没有成功连接到远程服务器时才发送错误响应
            try:
                if remote_socket is None:
                    client_socket.send(b'HTTP/1.1 502 Bad Gateway\r\n\r\n')
            except:
                pass
        except Exception as e:
            logger.error(f"[HTTPS] 隧道处理错误: {e}")
        finally:
            if remote_socket:
                try:
                    remote_socket.close()
                except:
                    pass
    
    def _handle_http_proxy(self, client_socket, method, url, request):
        """处理 HTTP 代理请求"""
        try:
            # 解析 URL
            if url.startswith('http://'):
                url = url[7:]
            
            # 分离 host 和 path
            if '/' in url:
                host_port, path = url.split('/', 1)
                path = '/' + path
            else:
                host_port = url
                path = '/'
            
            # 分离 host 和 port
            if ':' in host_port:
                host, port = host_port.split(':')
                port = int(port)
            else:
                host = host_port
                port = 80
            
            logger.info(f"[HTTP] 代理请求到 {host}:{port}{path}")
            
            # 重构请求
            new_request = self._rebuild_http_request(request, method, path, host)
            
            # 连接目标服务器
            remote_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            remote_socket.settimeout(10)
            remote_socket.connect((host, port))
            remote_socket.settimeout(None)
            
            # 发送请求
            remote_socket.send(new_request)
            
            # 接收并转发响应
            while True:
                try:
                    data = remote_socket.recv(self.buffer_size)
                    if not data:
                        break
                    client_socket.send(data)
                except:
                    break
            
            remote_socket.close()
            
        except Exception as e:
            logger.error(f"[HTTP] 代理错误: {e}")
            error_response = b'HTTP/1.1 502 Bad Gateway\r\n\r\n'
            client_socket.send(error_response)
    
    def _rebuild_http_request(self, request, method, path, host):
        """重构 HTTP 请求"""
        lines = request.split(b'\r\n')
        
        # 修改第一行为相对路径
        lines[0] = f'{method} {path} HTTP/1.1'.encode('utf-8')
        
        # 确保有正确的 Host 头
        new_lines = [lines[0]]
        has_host = False
        
        for line in lines[1:]:
            if line.lower().startswith(b'host:'):
                has_host = True
            if line.lower().startswith(b'proxy-connection:'):
                # 将 Proxy-Connection 改为 Connection
                line = b'Connection: ' + line.split(b':', 1)[1].strip()
            new_lines.append(line)
        
        if not has_host:
            new_lines.insert(1, f'Host: {host}'.encode('utf-8'))
        
        return b'\r\n'.join(new_lines)

    # ==================== 通用方法 ====================
    
    def _relay_data(self, client_socket, remote_socket):
        """在两个 socket 之间转发数据"""
        sockets = [client_socket, remote_socket]
        
        try:
            while True:
                try:
                    readable, _, exceptional = select.select(sockets, [], sockets, 60)
                except (ValueError, OSError) as e:
                    logger.debug(f"[RELAY] Select 错误: {e}")
                    break
                
                if exceptional:
                    logger.debug(f"[RELAY] Socket 异常，关闭连接")
                    break
                
                if not readable:
                    logger.debug(f"[RELAY] 超时，关闭连接")
                    break
                
                for sock in readable:
                    try:
                        data = sock.recv(self.buffer_size)
                        if not data:
                            logger.debug(f"[RELAY] 连接关闭")
                            return
                        
                        if sock is client_socket:
                            remote_socket.send(data)
                        else:
                            client_socket.send(data)
                    except socket.error as e:
                        logger.debug(f"[RELAY] 数据传输错误: {e}")
                        return
                    except Exception as e:
                        logger.error(f"[RELAY] 未预期错误: {e}")
                        return
        finally:
            try:
                remote_socket.close()
            except:
                pass


def main():
    """主函数"""
    import argparse
    
    parser = argparse.ArgumentParser(description='多协议代理服务器 (SOCKS5/HTTP/HTTPS)')
    parser.add_argument('--host', default='0.0.0.0', help='监听地址 (默认: 0.0.0.0)')
    parser.add_argument('--socks5-port', type=int, default=1080, help='SOCKS5 无认证端口 (默认: 1080)')
    parser.add_argument('--socks5-auth-port', type=int, default=1081, help='SOCKS5 认证端口 (默认: 1081)')
    parser.add_argument('--http-port', type=int, default=9200, help='HTTP/HTTPS 无认证端口 (默认: 9200)')
    parser.add_argument('--http-auth-port', type=int, default=9201, help='HTTP/HTTPS 认证端口 (默认: 9201)')
    
    args = parser.parse_args()
    
    print("=" * 50)
    print("多协议代理服务器")
    print("=" * 50)
    print(f"SOCKS5 代理 (无认证): {args.host}:{args.socks5_port}")
    print(f"SOCKS5 代理 (需认证): {args.host}:{args.socks5_auth_port}")
    print(f"HTTP/HTTPS 代理 (无认证): {args.host}:{args.http_port}")
    print(f"HTTP/HTTPS 代理 (需认证): {args.host}:{args.http_auth_port}")
    print(f"认证账号: admin:123456")
    print("=" * 50)
    print("按 Ctrl+C 停止服务器")
    print()
    
    proxy = ProxyServer(
        host=args.host,
        socks5_port=args.socks5_port,
        socks5_auth_port=args.socks5_auth_port,
        http_port=args.http_port,
        http_auth_port=args.http_auth_port
    )
    proxy.start()


if __name__ == '__main__':
    main()
