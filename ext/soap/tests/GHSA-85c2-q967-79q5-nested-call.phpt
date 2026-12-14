--TEST--
GHSA-85c2-q967-79q5: the reference map of a failed inner call is not used for the nodes of the outer one
--SKIPIF--
<?php if (!extension_loaded("soap")) die("skip soap extension not available"); ?>
--FILE--
<?php
/* A to_xml callback of the type map runs while the outer request is encoded. It makes
 * a call of its own, and the decoding of that answer fails after its first value went
 * into the reference map: the SoapFault skips the end of the inner call, and its map,
 * which destroys its entries as zvals, is still there when the encoding of the outer
 * request goes on. A node of the outer request stored in it was destroyed as a zval
 * (its name pointer decremented): the request came out with a broken element name and
 * the name was freed at a wrong address. */

class InnerClient extends SoapClient {
	function __doRequest($request, $location, $action, $version, $one_way = 0) {
		return '<?xml version="1.0" encoding="UTF-8"?>
<SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:ns1="urn:inner" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:SOAP-ENC="http://schemas.xmlsoap.org/soap/encoding/" SOAP-ENV:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
<SOAP-ENV:Body><ns1:getResponse>
<first xsi:type="SOAP-ENC:Struct"><a xsi:type="xsd:string">x</a></first>
<second xsi:type="xsd:int">not a number</second>
</ns1:getResponse></SOAP-ENV:Body></SOAP-ENV:Envelope>';
	}
}

class OuterClient extends SoapClient {
	public $request;

	function __doRequest($request, $location, $action, $version, $one_way = 0) {
		$this->request = $request;
		return '<?xml version="1.0" encoding="UTF-8"?>
<SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:ns1="urn:outer">
<SOAP-ENV:Body><ns1:sendResponse/></SOAP-ENV:Body></SOAP-ENV:Envelope>';
	}
}

function trigger_to_xml($value) {
	global $inner;

	try {
		$inner->get();
		echo "inner call: no fault\n";
	} catch (SoapFault $e) {
		echo "inner call: ", $e->getMessage(), "\n";
	}
	return '<trigger>ok</trigger>';
}

$inner = new InnerClient(null, array('location' => 'test://', 'uri' => 'urn:inner'));
$outer = new OuterClient(null, array(
	'location' => 'test://',
	'uri' => 'urn:outer',
	'typemap' => array(array('type_ns' => 'urn:t', 'type_name' => 'trigger', 'to_xml' => 'trigger_to_xml')),
));

$a = new stdClass;
$a->v = 1;
$b = new stdClass;
$b->v = 2;

$outer->send($a, new SoapVar('x', null, 'trigger', 'urn:t'), $b);

/* the three parameters, with their names */
var_dump(substr_count($outer->request, '<param0 '), substr_count($outer->request, '</param0>'));
var_dump(substr_count($outer->request, '<trigger'), substr_count($outer->request, '</trigger>'));
var_dump(substr_count($outer->request, '<param2 '), substr_count($outer->request, '</param2>'));

/* and once more, the maps of both calls are gone */
$outer->send($b, $a);
var_dump(substr_count($outer->request, '<param0 '), substr_count($outer->request, '<param1 '));
echo "done\n";
?>
--EXPECT--
inner call: SOAP-ERROR: Encoding: Violation of encoding rules
int(1)
int(1)
int(1)
int(1)
int(1)
int(1)
int(1)
int(1)
done
