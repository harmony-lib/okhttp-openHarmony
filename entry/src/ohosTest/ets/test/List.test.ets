
import HttpUrlTest from "./HttpUrlTest.test";
import FileSystemTest from "./io/FileSystem.test";
import DiskLruCacheTest from "./cache/DiskLruCacheTest.test";
import TlsVersionTest from "./TlsVersionTest.test";
import RouteTest from "./RouteTest.test";
import ResponseTest from "./ResponseTest.test";
import HttpHeadersTest from "./http/HttpHeadersTest.test";
import RequestBodyTest from "./RequestBodyTest.test";
import RequestTest from "./RequestTest.test";
import ProxySelectorTest from "./ProxySelectorTest.test"
import ProtocolTest from "./ProtocolTest.test"
import HeadersTest from "./HeadersTest.test"
import FormBodyTest from "./FormBodyTest.test"
import CookieTest from "./CookieTest.test"
import ConnectionSpecTest from "./ConnectionSpecTest.test"
import ConnectionPoolTest from "./ConnectionPoolTest.test"
import CipherSuiteTest from "./CipherSuiteTest.test"
import ChallengeTest from "./ChallengeTest.test"
import CertificatePinnerTest from "./CertificatePinnerTest.test"
import CacheTest from "./CacheTest.test"
import AddressTest from "./AddressTest.test"
import OkHostnameVerifierTest from "./tls/OkHostnameVerifierTest.test"
import RealConnectionPoolTest from "./connection/RealConnectionPoolTest.test"
// Connection 模块测试
import RouteDatabaseTest from "./connection/RouteDatabaseTest.test"
import RealCallTest from "./connection/RealCallTest.test"
import RealConnectionTest from "./connection/RealConnectionTest.test"
import RouteSelectorTest from "./connection/RouteSelectorTest.test"
import ExchangeFinderTest from "./connection/ExchangeFinderTest.test"
import ConnectionSpecSelectorTest from "./connection/ConnectionSpecSelectorTest.test"
import ExchangeTest from "./connection/ExchangeTest.test"
import ConnectInterceptorTest from "./connection/ConnectInterceptorTest.test"
// Socket 模块测试
import X509TrustManagerTest from "./Socket/X509TrustManagerTest.test"
import ProxyTest from "./Socket/ProxyTest.test"
// 集成测试
import HttpProxyRequestTest from "./IntegrationTest/HttpProxyRequestTest.test"
import HttpCacheRequestTest from "./IntegrationTest/HttpCacheRequestTest.test"
import HttpErrorRequestTest from "./IntegrationTest/HttpErrorRequestTest.test"
import WebSocketTest from "./IntegrationTest/WebSocketTest.test"
import HttpMultiRequestTest from "./IntegrationTest/HttpMultiRequestTest.test"
import HttpTimeoutRequestTest from "./IntegrationTest/HttpTimeoutRequestTest.test"
// http1 模块测试
import HeadersReaderTest from "./http1/HeadersReaderTest.test"
import Http1ExchangeCodecTest from "./http1/Http1ExchangeCodecTest.test"
import StatusLineTest from "./http/StatusLineTest.test"
import BridgeInterceptorTest from "./http/BridgeInterceptorTest.test"
import CallServerInterceptorTest from "./http/CallServerInterceptorTest.test"
import RequestLineTest from "./http/RequestLineTest.test"
import HttpMethodTest from "./http/HttpMethodTest.test"
import CacheInterceptorTest from "./cache/CacheInterceptorTest.test"
import CacheStrategyTest from "./cache/CacheStrategyTest.test"
import FaultHidingSinkTest from "./cache/FaultHidingSinkTest.test"
import CacheRequestTest from "./cache/CacheRequestTest.test"
import TaskQueueTest from "./concurrent/TaskQueueTest.test"
import MultipartReaderTest from "./MultipartReaderTest.test"
// ws 模块测试
import WebSocketBasicTest from './ws/WebSocketBasic.test'
// util 模块测试
import StringUtilTest from "./util/StringUtilTest.test"


export default function testsuite() {
  // 集成测试
  HttpTimeoutRequestTest()
  HttpCacheRequestTest()
  HttpErrorRequestTest()
  HttpProxyRequestTest()
  WebSocketTest()
  HttpMultiRequestTest()
  //
  HttpUrlTest()
  FileSystemTest()
  DiskLruCacheTest()
  TlsVersionTest()
  RouteTest()
  ResponseTest()
  HttpHeadersTest()
  RequestBodyTest()
  RequestTest()
  ProxySelectorTest()
  ProtocolTest()
  HeadersTest()
  FormBodyTest()
  CookieTest()
  ConnectionSpecTest()
  ConnectionPoolTest()
  CipherSuiteTest()
  ChallengeTest()
  CertificatePinnerTest()
  CacheTest()
  AddressTest()
  OkHostnameVerifierTest()
  RealConnectionPoolTest()
  MultipartReaderTest()
  // Connection 模块测试
  RouteDatabaseTest()
  RealCallTest()
  RealConnectionTest()
  RouteSelectorTest()
  ExchangeFinderTest()
  ConnectionSpecSelectorTest()
  ExchangeTest()
  ConnectInterceptorTest()
  // Socket 模块测试
  X509TrustManagerTest()
  ProxyTest()
  // http1 模块测试
  HeadersReaderTest()
  Http1ExchangeCodecTest()
  StatusLineTest()
  BridgeInterceptorTest()
  CallServerInterceptorTest()
  RequestLineTest()
  HttpMethodTest()
  CacheInterceptorTest()
  CacheStrategyTest()
  FaultHidingSinkTest()
  CacheRequestTest()
  TaskQueueTest()
  // ws 模块测试
  WebSocketBasicTest()
  // util 模块测试
  StringUtilTest()
}